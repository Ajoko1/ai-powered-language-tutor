;; Progress Tracker Smart Contract
;; Module to track learning progress and suggest personalized exercises
;; This contract monitors user performance, analytics, and generates recommendations

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u501))
(define-constant ERR_USER_NOT_FOUND (err u502))
(define-constant ERR_INVALID_PROGRESS_DATA (err u503))
(define-constant ERR_ACHIEVEMENT_NOT_FOUND (err u504))
(define-constant ERR_STREAK_CALCULATION_ERROR (err u505))
(define-constant ERR_ANALYTICS_ERROR (err u506))
(define-constant ERR_INVALID_TIME_PERIOD (err u507))

;; Progress tracking constants
(define-constant MIN_STUDY_TIME u1) ;; Minimum study time in minutes
(define-constant MAX_STUDY_TIME u600) ;; Maximum study time in minutes (10 hours)
(define-constant STREAK_THRESHOLD u1) ;; Minimum days for streak
(define-constant ACHIEVEMENT_UNLOCK_THRESHOLD u5) ;; Lessons needed for achievement
(define-constant ANALYTICS_HISTORY_DAYS u30) ;; Days of history to analyze

;; Achievement types
(define-constant ACHIEVEMENT_FIRST_LESSON u1)
(define-constant ACHIEVEMENT_STREAK_WEEK u2)
(define-constant ACHIEVEMENT_SCORE_MASTER u3)
(define-constant ACHIEVEMENT_CONSISTENT_LEARNER u4)
(define-constant ACHIEVEMENT_SKILL_ADVANCEMENT u5)

;; Data Variables
(define-data-var total-tracked-users uint u0)
(define-data-var total-study-sessions uint u0)
(define-data-var contract-active bool true)
(define-data-var analytics-last-updated uint u0)

;; Data Maps

;; User learning analytics and metrics
(define-map user-analytics
    principal
    {
        total-study-time: uint,
        total-sessions: uint,
        current-streak: uint,
        longest-streak: uint,
        last-study-date: uint,
        average-session-length: uint,
        consistency-score: uint,
        learning-velocity: uint,
        weak-areas: (list 4 uint),
        strong-areas: (list 4 uint),
        preferred-study-times: (list 3 uint),
        is-active: bool
    }
)

;; Daily progress tracking
(define-map daily-progress
    { user: principal, date: uint }
    {
        lessons-completed: uint,
        study-time: uint,
        average-score: uint,
        sessions: uint,
        topics-covered: (list 5 uint),
        difficulty-levels: (list 4 uint),
        notes: (string-ascii 200),
        mood-rating: uint
    }
)

;; Weekly progress summaries
(define-map weekly-summaries
    { user: principal, week: uint }
    {
        total-lessons: uint,
        total-time: uint,
        average-score: uint,
        streak-maintained: bool,
        goals-achieved: uint,
        improvement-areas: (list 3 uint),
        strengths-developed: (list 3 uint),
        week-rating: uint
    }
)

;; User achievements and milestones
(define-map user-achievements
    { user: principal, achievement-id: uint }
    {
        achievement-type: uint,
        title: (string-ascii 100),
        description: (string-ascii 300),
        earned-at: uint,
        progress-value: uint,
        is-featured: bool
    }
)

;; Exercise recommendations
(define-map exercise-recommendations
    principal
    {
        recommended-exercises: (list 10 uint),
        difficulty-adjustments: (list 10 uint),
        focus-areas: (list 5 uint),
        estimated-time: uint,
        priority-level: uint,
        generated-at: uint,
        reason-codes: (list 10 uint),
        is-valid: bool
    }
)

;; Learning goals and targets
(define-map user-goals
    { user: principal, goal-id: uint }
    {
        goal-type: uint, ;; 1=Daily, 2=Weekly, 3=Monthly, 4=Skill-based
        target-value: uint,
        current-progress: uint,
        deadline: uint,
        is-active: bool,
        created-at: uint,
        completed-at: uint,
        reward-points: uint
    }
)

;; Performance insights and trends
(define-map performance-insights
    principal
    {
        learning-trend: uint, ;; 1=Improving, 2=Stable, 3=Declining
        skill-gaps: (list 5 uint),
        recommended-focus: uint,
        predicted-completion: uint,
        confidence-level: uint,
        last-assessment: uint,
        insight-summary: (string-ascii 500)
    }
)

;; Private Functions

;; Calculate learning streak for user
(define-private (calculate-streak (user principal) (current-date uint))
    (match (map-get? user-analytics user)
        analytics
        (let
            (
                (last-date (get last-study-date analytics))
                (current-streak (get current-streak analytics))
            )
            (if (is-eq (- current-date last-date) u1)
                (+ current-streak u1) ;; Consecutive day
                (if (is-eq current-date last-date)
                    current-streak ;; Same day
                    u1 ;; Reset streak
                )
            )
        )
        u1 ;; First day streak
    )
)

;; Calculate consistency score based on study patterns
(define-private (calculate-consistency-score (user principal))
    (match (map-get? user-analytics user)
        analytics
        (let
            (
                (streak (get current-streak analytics))
                (sessions (get total-sessions analytics))
                (avg-length (get average-session-length analytics))
            )
            (if (> sessions u0)
                (+ (if (< streak u30) streak u30) (/ (* avg-length u2) u100))
                u0
            )
        )
        u0
    )
)

;; Determine learning velocity based on recent progress
(define-private (calculate-learning-velocity (user principal))
    (match (map-get? user-analytics user)
        analytics
        (let
            (
                (total-time (get total-study-time analytics))
                (sessions (get total-sessions analytics))
                (streak (get current-streak analytics))
            )
            (if (and (> sessions u0) (> total-time u0))
                (+ (/ (* sessions u100) total-time) (* streak u5))
                u0
            )
        )
        u0
    )
)

;; Generate personalized exercise recommendations
(define-private (generate-exercise-recommendations (user principal))
    (match (map-get? user-analytics user)
        analytics
        (let
            (
                (weak-areas (get weak-areas analytics))
                (consistency (get consistency-score analytics))
            )
            (if (< consistency u50)
                (list u1 u2 u3) ;; Basic reinforcement exercises
                (list u4 u5 u6 u7 u8) ;; Advanced challenge exercises
            )
        )
        (list u1 u2 u3) ;; Default recommendations for new users
    )
)

;; Check if user qualifies for achievement
(define-private (check-achievement-eligibility (user principal) (achievement-type uint))
    (match (map-get? user-analytics user)
        analytics
        (if (is-eq achievement-type ACHIEVEMENT_FIRST_LESSON)
            (>= (get total-sessions analytics) u1)
            (if (is-eq achievement-type ACHIEVEMENT_STREAK_WEEK)
                (>= (get current-streak analytics) u7)
                (if (is-eq achievement-type ACHIEVEMENT_SCORE_MASTER)
                    (>= (get consistency-score analytics) u90)
                    (if (is-eq achievement-type ACHIEVEMENT_CONSISTENT_LEARNER)
                        (and (>= (get current-streak analytics) u30)
                             (>= (get total-sessions analytics) u50))
                        false
                    )
                )
            )
        )
        false
    )
)

;; Public Functions

;; Initialize user progress tracking
(define-public (initialize-user-tracking (user principal))
    (begin
        (asserts! (var-get contract-active) ERR_NOT_AUTHORIZED)
        
        ;; Update total tracked users if new
        (if (is-none (map-get? user-analytics user))
            (var-set total-tracked-users (+ (var-get total-tracked-users) u1))
            true
        )
        
        (map-set user-analytics user
            {
                total-study-time: u0,
                total-sessions: u0,
                current-streak: u0,
                longest-streak: u0,
                last-study-date: u0,
                average-session-length: u0,
                consistency-score: u0,
                learning-velocity: u0,
                weak-areas: (list),
                strong-areas: (list),
                preferred-study-times: (list),
                is-active: true
            }
        )
        
        (ok "User tracking initialized successfully")
    )
)

;; Record a study session
(define-public (record-study-session (user principal) (session-duration uint) (topics (list 5 uint)) (performance-score uint))
    (let
        (
            (current-analytics (unwrap! (map-get? user-analytics user) ERR_USER_NOT_FOUND))
            (current-date (/ stacks-block-height u144)) ;; Approximate daily blocks
        )
        (asserts! (and (>= session-duration MIN_STUDY_TIME) (<= session-duration MAX_STUDY_TIME)) ERR_INVALID_PROGRESS_DATA)
        (asserts! (and (>= performance-score u0) (<= performance-score u100)) ERR_INVALID_PROGRESS_DATA)
        (asserts! (get is-active current-analytics) ERR_NOT_AUTHORIZED)
        
        (let
            (
                (new-streak (calculate-streak user current-date))
                (total-time (+ (get total-study-time current-analytics) session-duration))
                (total-sessions (+ (get total-sessions current-analytics) u1))
                (new-avg-length (/ total-time total-sessions))
                (new-consistency (calculate-consistency-score user))
                (new-velocity (calculate-learning-velocity user))
            )
            
            ;; Update user analytics
            (map-set user-analytics user
                (merge current-analytics {
                    total-study-time: total-time,
                    total-sessions: total-sessions,
                    current-streak: new-streak,
                    longest-streak: (if (> new-streak (get longest-streak current-analytics)) new-streak (get longest-streak current-analytics)),
                    last-study-date: current-date,
                    average-session-length: new-avg-length,
                    consistency-score: new-consistency,
                    learning-velocity: new-velocity
                })
            )
            
            ;; Record daily progress
            (match (map-get? daily-progress { user: user, date: current-date })
                existing-progress
                (map-set daily-progress { user: user, date: current-date }
                    (merge existing-progress {
                        lessons-completed: (+ (get lessons-completed existing-progress) u1),
                        study-time: (+ (get study-time existing-progress) session-duration),
                        sessions: (+ (get sessions existing-progress) u1),
                        topics-covered: topics
                    })
                )
                (map-set daily-progress { user: user, date: current-date }
                    {
                        lessons-completed: u1,
                        study-time: session-duration,
                        average-score: performance-score,
                        sessions: u1,
                        topics-covered: topics,
                        difficulty-levels: (list u1),
                        notes: "",
                        mood-rating: u3 ;; Default neutral mood
                    }
                )
            )
            
            ;; Update global session counter
            (var-set total-study-sessions (+ (var-get total-study-sessions) u1))
            
            (ok "Study session recorded successfully")
        )
    )
)

;; Award achievement to user
(define-public (award-achievement (user principal) (achievement-type uint) (title (string-ascii 100)) (description (string-ascii 300)))
    (let
        (
            (achievement-id (+ achievement-type (* user-principal-to-uint u1000)))
        )
        (asserts! (check-achievement-eligibility user achievement-type) ERR_NOT_AUTHORIZED)
        (asserts! (is-none (map-get? user-achievements { user: user, achievement-id: achievement-id })) (err u508))
        
        (map-set user-achievements { user: user, achievement-id: achievement-id }
            {
                achievement-type: achievement-type,
                title: title,
                description: description,
                earned-at: stacks-block-height,
                progress-value: u100,
                is-featured: true
            }
        )
        
        (ok achievement-id)
    )
)

;; Generate personalized recommendations
(define-public (generate-recommendations (user principal))
    (let
        (
            (user-analytics-data (unwrap! (map-get? user-analytics user) ERR_USER_NOT_FOUND))
            (recommendations (generate-exercise-recommendations user))
            (estimated-time (get average-session-length user-analytics-data))
        )
        (map-set exercise-recommendations user
            {
                recommended-exercises: recommendations,
                difficulty-adjustments: (list u0 u1 u0 u2 u1),
                focus-areas: (get weak-areas user-analytics-data),
                estimated-time: estimated-time,
                priority-level: (get consistency-score user-analytics-data),
                generated-at: stacks-block-height,
                reason-codes: (list u1 u2 u3),
                is-valid: true
            }
        )
        
        (ok recommendations)
    )
)

;; Set learning goal for user
(define-public (set-learning-goal (user principal) (goal-type uint) (target-value uint) (deadline uint))
    (let
        (
            (goal-id (+ goal-type (* (user-principal-to-uint user) u100)))
        )
        (asserts! (and (>= goal-type u1) (<= goal-type u4)) ERR_INVALID_PROGRESS_DATA)
        (asserts! (> target-value u0) ERR_INVALID_PROGRESS_DATA)
        (asserts! (> deadline stacks-block-height) ERR_INVALID_TIME_PERIOD)
        
        (map-set user-goals { user: user, goal-id: goal-id }
            {
                goal-type: goal-type,
                target-value: target-value,
                current-progress: u0,
                deadline: deadline,
                is-active: true,
                created-at: stacks-block-height,
                completed-at: u0,
                reward-points: (* target-value u10)
            }
        )
        
        (ok goal-id)
    )
)

;; Update goal progress
(define-public (update-goal-progress (user principal) (goal-id uint) (progress-increment uint))
    (let
        (
            (goal (unwrap! (map-get? user-goals { user: user, goal-id: goal-id }) (err u509)))
        )
        (asserts! (get is-active goal) ERR_NOT_AUTHORIZED)
        (asserts! (or (is-eq tx-sender user) (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
        
        (let
            (
                (new-progress (+ (get current-progress goal) progress-increment))
                (target (get target-value goal))
                (is-completed (>= new-progress target))
            )
            
            (map-set user-goals { user: user, goal-id: goal-id }
                (merge goal {
                    current-progress: new-progress,
                    is-active: (not is-completed),
                    completed-at: (if is-completed stacks-block-height u0)
                })
            )
            
            (ok is-completed)
        )
    )
)

;; Generate performance insights
(define-public (analyze-user-performance (user principal))
    (let
        (
            (analytics (unwrap! (map-get? user-analytics user) ERR_USER_NOT_FOUND))
            (consistency (get consistency-score analytics))
            (velocity (get learning-velocity analytics))
        )
        (let
            (
                (trend (if (> consistency u70) u1 (if (> consistency u40) u2 u3)))
                (confidence (/ (+ consistency velocity) u2))
            )
            
            (map-set performance-insights user
                {
                    learning-trend: trend,
                    skill-gaps: (get weak-areas analytics),
                    recommended-focus: (if (> trend u2) u1 u2),
                    predicted-completion: (+ stacks-block-height (* velocity u100)),
                    confidence-level: confidence,
                    last-assessment: stacks-block-height,
                    insight-summary: "Performance analysis completed"
                }
            )
            
            (ok trend)
        )
    )
)

;; Helper function to convert principal to uint (simplified)
(define-private (user-principal-to-uint (user principal))
    (mod (unwrap-panic (principal-destruct? user)) u1000000)
)

;; Read-only functions

;; Get user analytics
(define-read-only (get-user-analytics (user principal))
    (map-get? user-analytics user)
)

;; Get daily progress
(define-read-only (get-daily-progress (user principal) (date uint))
    (map-get? daily-progress { user: user, date: date })
)

;; Get weekly summary
(define-read-only (get-weekly-summary (user principal) (week uint))
    (map-get? weekly-summaries { user: user, week: week })
)

;; Get user achievements
(define-read-only (get-user-achievement (user principal) (achievement-id uint))
    (map-get? user-achievements { user: user, achievement-id: achievement-id })
)

;; Get exercise recommendations
(define-read-only (get-recommendations (user principal))
    (map-get? exercise-recommendations user)
)

;; Get learning goal
(define-read-only (get-learning-goal (user principal) (goal-id uint))
    (map-get? user-goals { user: user, goal-id: goal-id })
)

;; Get performance insights
(define-read-only (get-performance-insights (user principal))
    (map-get? performance-insights user)
)

;; Get total tracked users
(define-read-only (get-total-tracked-users)
    (var-get total-tracked-users)
)

;; Get total study sessions
(define-read-only (get-total-study-sessions)
    (var-get total-study-sessions)
)

;; Check if contract is active
(define-read-only (is-tracking-active)
    (var-get contract-active)
)

