;; Lesson Generator Smart Contract
;; Module for dynamically generating lessons based on user skill level
;; This contract manages lesson creation, skill assessment, and difficulty progression

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_INVALID_SKILL_LEVEL (err u402))
(define-constant ERR_LESSON_NOT_FOUND (err u403))
(define-constant ERR_INVALID_LESSON_TYPE (err u404))
(define-constant ERR_USER_NOT_FOUND (err u405))
(define-constant ERR_LESSON_ALREADY_COMPLETED (err u406))
(define-constant ERR_INSUFFICIENT_SCORE (err u407))

;; Skill levels: 1=Beginner, 2=Intermediate, 3=Advanced, 4=Expert
(define-constant MIN_SKILL_LEVEL u1)
(define-constant MAX_SKILL_LEVEL u4)
(define-constant MIN_LESSON_SCORE u0)
(define-constant MAX_LESSON_SCORE u100)
(define-constant PASSING_SCORE u70)

;; Lesson types: 1=Vocabulary, 2=Grammar, 3=Conversation, 4=Pronunciation
(define-constant LESSON_VOCABULARY u1)
(define-constant LESSON_GRAMMAR u2)
(define-constant LESSON_CONVERSATION u3)
(define-constant LESSON_PRONUNCIATION u4)

;; Data Variables
(define-data-var lesson-counter uint u0)
(define-data-var total-users uint u0)
(define-data-var contract-active bool true)

;; Data Maps

;; User profiles with skill levels and learning preferences
(define-map user-profiles
    principal
    {
        skill-level: uint,
        total-lessons: uint,
        completed-lessons: uint,
        average-score: uint,
        preferred-lesson-types: (list 4 uint),
        last-activity: uint,
        is-active: bool
    }
)

;; Lesson metadata and content structure
(define-map lessons
    uint
    {
        lesson-id: uint,
        lesson-type: uint,
        skill-level: uint,
        title: (string-ascii 100),
        description: (string-ascii 500),
        difficulty-rating: uint,
        estimated-duration: uint,
        learning-objectives: (list 5 (string-ascii 100)),
        prerequisite-lessons: (list 3 uint),
        creator: principal,
        created-at: uint,
        is-active: bool
    }
)

;; User lesson progress and completion status
(define-map user-lesson-progress
    { user: principal, lesson-id: uint }
    {
        status: uint, ;; 1=Not Started, 2=In Progress, 3=Completed, 4=Failed
        score: uint,
        attempts: uint,
        time-spent: uint,
        completed-at: uint,
        feedback-rating: uint
    }
)

;; Skill assessments and progression tracking
(define-map skill-assessments
    { user: principal, assessment-id: uint }
    {
        skill-level-before: uint,
        skill-level-after: uint,
        assessment-score: uint,
        areas-of-improvement: (list 4 uint),
        strengths: (list 4 uint),
        assessed-at: uint,
        assessor: principal
    }
)

;; Lesson recommendations based on user performance
(define-map lesson-recommendations
    principal
    {
        recommended-lessons: (list 10 uint),
        recommendation-reasons: (list 10 (string-ascii 200)),
        priority-scores: (list 10 uint),
        generated-at: uint,
        is-valid: bool
    }
)

;; Private Functions

;; Calculate user's performance metrics
(define-private (calculate-performance-metrics (user principal))
    (match (map-get? user-profiles user)
        user-data
        (let
            (
                (completed (get completed-lessons user-data))
                (total (get total-lessons user-data))
                (avg-score (get average-score user-data))
            )
            (if (> total u0)
                (+ (/ (* completed u100) total) (/ avg-score u2))
                u0
            )
        )
        u0
    )
)

;; Determine appropriate skill level based on performance
(define-private (determine-skill-level (performance-score uint))
    (if (<= performance-score u30)
        u1 ;; Beginner
        (if (<= performance-score u60)
            u2 ;; Intermediate
            (if (<= performance-score u85)
                u3 ;; Advanced
                u4 ;; Expert
            )
        )
    )
)

;; Validate lesson type
(define-private (is-valid-lesson-type (lesson-type uint))
    (and (>= lesson-type u1) (<= lesson-type u4))
)

;; Check if user has completed prerequisite lessons
(define-private (has-completed-prerequisites (user principal) (prerequisites (list 3 uint)))
    (fold check-prerequisite-completion prerequisites true)
)

(define-private (check-prerequisite-completion (lesson-id uint) (all-completed bool))
    (if all-completed
        (match (map-get? user-lesson-progress { user: tx-sender, lesson-id: lesson-id })
            progress
            (is-eq (get status progress) u3) ;; Completed status
            false
        )
        false
    )
)

;; Generate lesson recommendations based on user profile
(define-private (generate-recommendations (user principal) (skill-level uint))
    (let
        (
            (user-lessons (default-to u0 (get completed-lessons (map-get? user-profiles user))))
            (performance (calculate-performance-metrics user))
        )
        (if (< performance u50)
            (list u1 u2 u3) ;; Basic lessons for struggling users
            (list u4 u5 u6 u7 u8) ;; Advanced lessons for performing users
        )
    )
)

;; Public Functions

;; Initialize or update user profile
(define-public (create-user-profile (skill-level uint) (preferred-types (list 4 uint)))
    (begin
        (asserts! (and (>= skill-level MIN_SKILL_LEVEL) (<= skill-level MAX_SKILL_LEVEL)) ERR_INVALID_SKILL_LEVEL)
        (asserts! (var-get contract-active) ERR_NOT_AUTHORIZED)
        
        ;; Update user count if new user
        (if (is-none (map-get? user-profiles tx-sender))
            (var-set total-users (+ (var-get total-users) u1))
            true
        )
        
        (map-set user-profiles tx-sender
            {
                skill-level: skill-level,
                total-lessons: u0,
                completed-lessons: u0,
                average-score: u0,
                preferred-lesson-types: preferred-types,
                last-activity: stacks-stacks-block-height,
                is-active: true
            }
        )
        (ok "User profile created successfully")
    )
)

;; Create a new lesson
(define-public (create-lesson 
    (lesson-type uint)
    (skill-level uint)
    (title (string-ascii 100))
    (description (string-ascii 500))
    (difficulty-rating uint)
    (duration uint)
    (objectives (list 5 (string-ascii 100)))
    (prerequisites (list 3 uint))
)
    (let
        (
            (lesson-id (+ (var-get lesson-counter) u1))
        )
        (asserts! (is-valid-lesson-type lesson-type) ERR_INVALID_LESSON_TYPE)
        (asserts! (and (>= skill-level MIN_SKILL_LEVEL) (<= skill-level MAX_SKILL_LEVEL)) ERR_INVALID_SKILL_LEVEL)
        (asserts! (and (>= difficulty-rating u1) (<= difficulty-rating u10)) (err u408))
        (asserts! (var-get contract-active) ERR_NOT_AUTHORIZED)
        
        (var-set lesson-counter lesson-id)
        
        (map-set lessons lesson-id
            {
                lesson-id: lesson-id,
                lesson-type: lesson-type,
                skill-level: skill-level,
                title: title,
                description: description,
                difficulty-rating: difficulty-rating,
                estimated-duration: duration,
                learning-objectives: objectives,
                prerequisite-lessons: prerequisites,
                creator: tx-sender,
                created-at: stacks-block-height,
                is-active: true
            }
        )
        
        (ok lesson-id)
    )
)

;; Start a lesson for a user
(define-public (start-lesson (lesson-id uint))
    (let
        (
            (user-profile (unwrap! (map-get? user-profiles tx-sender) ERR_USER_NOT_FOUND))
            (lesson (unwrap! (map-get? lessons lesson-id) ERR_LESSON_NOT_FOUND))
        )
        (asserts! (get is-active lesson) ERR_LESSON_NOT_FOUND)
        (asserts! (get is-active user-profile) ERR_NOT_AUTHORIZED)
        (asserts! (has-completed-prerequisites tx-sender (get prerequisite-lessons lesson)) (err u409))
        
        ;; Check if already in progress or completed
        (match (map-get? user-lesson-progress { user: tx-sender, lesson-id: lesson-id })
            existing-progress
            (asserts! (not (or (is-eq (get status existing-progress) u2)
                              (is-eq (get status existing-progress) u3))) (err u410))
            true
        )
        
        (map-set user-lesson-progress { user: tx-sender, lesson-id: lesson-id }
            {
                status: u2, ;; In Progress
                score: u0,
                attempts: u1,
                time-spent: u0,
                completed-at: u0,
                feedback-rating: u0
            }
        )
        
        ;; Update user's total lessons
        (map-set user-profiles tx-sender
            (merge user-profile { 
                total-lessons: (+ (get total-lessons user-profile) u1),
                last-activity: stacks-block-height
            })
        )
        
        (ok "Lesson started successfully")
    )
)

;; Complete a lesson with score
(define-public (complete-lesson (lesson-id uint) (score uint) (time-spent uint) (feedback uint))
    (let
        (
            (user-profile (unwrap! (map-get? user-profiles tx-sender) ERR_USER_NOT_FOUND))
            (lesson-progress (unwrap! (map-get? user-lesson-progress { user: tx-sender, lesson-id: lesson-id }) ERR_LESSON_NOT_FOUND))
        )
        (asserts! (and (>= score MIN_LESSON_SCORE) (<= score MAX_LESSON_SCORE)) ERR_INSUFFICIENT_SCORE)
        (asserts! (is-eq (get status lesson-progress) u2) (err u411)) ;; Must be in progress
        (asserts! (and (>= feedback u1) (<= feedback u5)) (err u412))
        
        (let
            (
                (final-status (if (>= score PASSING_SCORE) u3 u4)) ;; Completed or Failed
                (completed-count (if (>= score PASSING_SCORE) 
                                   (+ (get completed-lessons user-profile) u1)
                                   (get completed-lessons user-profile)))
                (current-avg (get average-score user-profile))
                (total-completed (get completed-lessons user-profile))
                (new-avg (if (> total-completed u0)
                           (/ (+ (* current-avg total-completed) score) (+ total-completed u1))
                           score))
            )
            
            ;; Update lesson progress
            (map-set user-lesson-progress { user: tx-sender, lesson-id: lesson-id }
                (merge lesson-progress {
                    status: final-status,
                    score: score,
                    attempts: (+ (get attempts lesson-progress) u1),
                    time-spent: (+ (get time-spent lesson-progress) time-spent),
                    completed-at: stacks-block-height,
                    feedback-rating: feedback
                })
            )
            
            ;; Update user profile
            (map-set user-profiles tx-sender
                (merge user-profile {
                    completed-lessons: completed-count,
                    average-score: new-avg,
                    last-activity: stacks-block-height
                })
            )
            
            (ok final-status)
        )
    )
)

;; Get lesson recommendations for user
(define-public (get-lesson-recommendations (user principal))
    (let
        (
            (user-profile (unwrap! (map-get? user-profiles user) ERR_USER_NOT_FOUND))
            (skill-level (get skill-level user-profile))
            (recommendations (generate-recommendations user skill-level))
        )
        (map-set lesson-recommendations user
            {
                recommended-lessons: recommendations,
                recommendation-reasons: (list 
                    "Based on skill level" 
                    "Continuation of learning path" 
                    "Popular among similar users"
                ),
                priority-scores: (list u90 u80 u70),
                generated-at: stacks-block-height,
                is-valid: true
            }
        )
        (ok recommendations)
    )
)

;; Update user skill level based on assessment
(define-public (update-skill-level (user principal) (new-skill-level uint) (assessment-score uint))
    (let
        (
            (user-profile (unwrap! (map-get? user-profiles user) ERR_USER_NOT_FOUND))
            (current-level (get skill-level user-profile))
        )
        (asserts! (or (is-eq tx-sender CONTRACT_OWNER) (is-eq tx-sender user)) ERR_NOT_AUTHORIZED)
        (asserts! (and (>= new-skill-level MIN_SKILL_LEVEL) (<= new-skill-level MAX_SKILL_LEVEL)) ERR_INVALID_SKILL_LEVEL)
        
        (map-set user-profiles user
            (merge user-profile {
                skill-level: new-skill-level,
                last-activity: stacks-block-height
            })
        )
        
        (ok "Skill level updated successfully")
    )
)

;; Read-only functions

;; Get user profile
(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles user)
)

;; Get lesson details
(define-read-only (get-lesson (lesson-id uint))
    (map-get? lessons lesson-id)
)

;; Get user lesson progress
(define-read-only (get-user-lesson-progress (user principal) (lesson-id uint))
    (map-get? user-lesson-progress { user: user, lesson-id: lesson-id })
)

;; Get total lesson count
(define-read-only (get-lesson-count)
    (var-get lesson-counter)
)

;; Get total user count
(define-read-only (get-user-count)
    (var-get total-users)
)

;; Get contract status
(define-read-only (is-contract-active)
    (var-get contract-active)
)

