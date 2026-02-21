;; Passion Project Becomes Chore Threshold Contract
;; Detecting when fun coding turns into obligation
;; Monitors the transition from passion to burden

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-score (err u201))
(define-constant err-project-not-found (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-task (err u204))
(define-constant err-already-exists (err u205))

;; Enthusiasm thresholds (0-100 scale)
(define-constant enthusiasm-critical u30)
(define-constant enthusiasm-warning u50)
(define-constant enthusiasm-healthy u70)

;; Behavioral thresholds
(define-constant procrastination-threshold u5)
(define-constant context-switch-warning u10)
(define-constant abandonment-risk-threshold u75)

;; Data Variables
(define-data-var total-projects uint u0)
(define-data-var total-tasks-completed uint u0)
(define-data-var global-enthusiasm-average uint u70)

;; Data Maps

;; Track individual projects
(define-map projects
  { owner: principal, project-id: uint }
  {
    project-name: (string-ascii 50),
    creation-block: uint,
    last-activity-block: uint,
    enthusiasm-score: uint,
    total-tasks: uint,
    completed-tasks: uint,
    abandoned-tasks: uint,
    is-active: bool
  }
)

;; Track individual tasks
(define-map tasks
  { owner: principal, project-id: uint, task-id: uint }
  {
    task-description: (string-ascii 100),
    enthusiasm-rating: uint,  ;; 0-100 score
    time-to-complete: uint,   ;; blocks
    procrastination-count: uint,
    status: (string-ascii 20),
    created-block: uint,
    completed-block: uint
  }
)

;; Track developer behavior patterns
(define-map developer-patterns
  { developer: principal }
  {
    total-projects: uint,
    active-projects: uint,
    abandoned-projects: uint,
    average-enthusiasm: uint,
    context-switches: uint,
    total-procrastinations: uint,
    chore-threshold-reached: bool
  }
)

;; Track enthusiasm trends over time
(define-map enthusiasm-trends
  { developer: principal, period: uint }
  {
    average-enthusiasm: uint,
    trend-direction: (string-ascii 10),  ;; "up", "down", "stable"
    project-count: uint
  }
)

;; Track obligation vs enjoyment ratios
(define-map obligation-metrics
  { developer: principal }
  {
    obligation-score: uint,   ;; 0-100
    enjoyment-score: uint,    ;; 0-100
    ratio: uint,              ;; obligation/enjoyment * 100
    last-updated: uint
  }
)

;; Read-only functions

;; Get project details
(define-read-only (get-project (owner principal) (project-id uint))
  (map-get? projects { owner: owner, project-id: project-id })
)

;; Get task details
(define-read-only (get-task (owner principal) (project-id uint) (task-id uint))
  (map-get? tasks { owner: owner, project-id: project-id, task-id: task-id })
)

;; Get developer patterns
(define-read-only (get-developer-patterns (developer principal))
  (map-get? developer-patterns { developer: developer })
)

;; Get enthusiasm trend
(define-read-only (get-enthusiasm-trend (developer principal) (period uint))
  (map-get? enthusiasm-trends { developer: developer, period: period })
)

;; Get obligation metrics
(define-read-only (get-obligation-metrics (developer principal))
  (map-get? obligation-metrics { developer: developer })
)

;; Calculate if project has become a chore
(define-read-only (has-become-chore (owner principal) (project-id uint))
  (let (
    (project (unwrap! (get-project owner project-id) err-project-not-found))
    (patterns (unwrap! (get-developer-patterns owner) err-unauthorized))
  )
    (ok {
      is-chore: (or
        (<= (get enthusiasm-score project) enthusiasm-critical)
        (>= (get context-switches patterns) context-switch-warning)
        (get chore-threshold-reached patterns)
      ),
      enthusiasm: (get enthusiasm-score project),
      risk-level: (calculate-chore-risk-level (get enthusiasm-score project) patterns)
    })
  )
)

;; Check overall burnout from obligation
(define-read-only (check-obligation-burnout (developer principal))
  (let (
    (metrics (unwrap! (get-obligation-metrics developer) (err u404)))
    (patterns (unwrap! (get-developer-patterns developer) (err u404)))
  )
    (ok {
      at-risk: (>= (get ratio metrics) abandonment-risk-threshold),
      obligation-score: (get obligation-score metrics),
      enjoyment-score: (get enjoyment-score metrics),
      ratio: (get ratio metrics),
      recommendation: (get-recommendation metrics patterns)
    })
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-projects: (var-get total-projects),
    total-tasks: (var-get total-tasks-completed),
    average-enthusiasm: (var-get global-enthusiasm-average)
  })
)

;; Public functions

;; Create a new project
(define-public (create-project (project-name (string-ascii 50)) (initial-enthusiasm uint))
  (let (
    (owner tx-sender)
    (patterns (default-to
      { total-projects: u0, active-projects: u0, abandoned-projects: u0,
        average-enthusiasm: u70, context-switches: u0, total-procrastinations: u0,
        chore-threshold-reached: false }
      (get-developer-patterns owner)))
    (project-id (+ (get total-projects patterns) u1))
  )
    ;; Validate enthusiasm score
    (asserts! (and (>= initial-enthusiasm u0) (<= initial-enthusiasm u100)) err-invalid-score)
    
    ;; Create project
    (map-set projects
      { owner: owner, project-id: project-id }
      {
        project-name: project-name,
        creation-block: stacks-block-height,
        last-activity-block: stacks-block-height,
        enthusiasm-score: initial-enthusiasm,
        total-tasks: u0,
        completed-tasks: u0,
        abandoned-tasks: u0,
        is-active: true
      }
    )
    
    ;; Update developer patterns
    (map-set developer-patterns
      { developer: owner }
      {
        total-projects: (+ (get total-projects patterns) u1),
        active-projects: (+ (get active-projects patterns) u1),
        abandoned-projects: (get abandoned-projects patterns),
        average-enthusiasm: (calculate-new-average 
          (get average-enthusiasm patterns)
          (get total-projects patterns)
          initial-enthusiasm),
        context-switches: (get context-switches patterns),
        total-procrastinations: (get total-procrastinations patterns),
        chore-threshold-reached: (get chore-threshold-reached patterns)
      }
    )
    
    ;; Update global stats
    (var-set total-projects (+ (var-get total-projects) u1))
    
    (ok project-id)
  )
)

;; Add a task to a project
(define-public (add-task (project-id uint) (task-description (string-ascii 100)) (enthusiasm-rating uint))
  (let (
    (owner tx-sender)
    (project (unwrap! (get-project owner project-id) err-project-not-found))
    (task-id (+ (get total-tasks project) u1))
  )
    ;; Validate
    (asserts! (get is-active project) err-unauthorized)
    (asserts! (and (>= enthusiasm-rating u0) (<= enthusiasm-rating u100)) err-invalid-score)
    
    ;; Create task
    (map-set tasks
      { owner: owner, project-id: project-id, task-id: task-id }
      {
        task-description: task-description,
        enthusiasm-rating: enthusiasm-rating,
        time-to-complete: u0,
        procrastination-count: u0,
        status: "pending",
        created-block: stacks-block-height,
        completed-block: u0
      }
    )
    
    ;; Update project
    (map-set projects
      { owner: owner, project-id: project-id }
      (merge project {
        total-tasks: task-id,
        last-activity-block: stacks-block-height,
        enthusiasm-score: (calculate-new-average 
          (get enthusiasm-score project)
          (get total-tasks project)
          enthusiasm-rating)
      })
    )
    
    (ok task-id)
  )
)

;; Complete a task
(define-public (complete-task (project-id uint) (task-id uint) (final-enthusiasm uint))
  (let (
    (owner tx-sender)
    (task (unwrap! (get-task owner project-id task-id) err-invalid-task))
    (project (unwrap! (get-project owner project-id) err-project-not-found))
  )
    ;; Validate
    (asserts! (is-eq (get status task) "pending") err-invalid-task)
    (asserts! (and (>= final-enthusiasm u0) (<= final-enthusiasm u100)) err-invalid-score)
    
    ;; Update task
    (map-set tasks
      { owner: owner, project-id: project-id, task-id: task-id }
      (merge task {
        status: "completed",
        completed-block: stacks-block-height,
        time-to-complete: (- stacks-block-height (get created-block task)),
        enthusiasm-rating: final-enthusiasm
      })
    )
    
    ;; Update project
    (map-set projects
      { owner: owner, project-id: project-id }
      (merge project {
        completed-tasks: (+ (get completed-tasks project) u1),
        last-activity-block: stacks-block-height
      })
    )
    
    ;; Update global stats
    (var-set total-tasks-completed (+ (var-get total-tasks-completed) u1))
    
    ;; Update obligation metrics
    (update-obligation-metrics owner final-enthusiasm)
    
    (ok true)
  )
)

;; Record procrastination
(define-public (record-procrastination (project-id uint) (task-id uint))
  (let (
    (owner tx-sender)
    (task (unwrap! (get-task owner project-id task-id) err-invalid-task))
    (patterns (unwrap! (get-developer-patterns owner) err-unauthorized))
  )
    ;; Update task
    (map-set tasks
      { owner: owner, project-id: project-id, task-id: task-id }
      (merge task {
        procrastination-count: (+ (get procrastination-count task) u1)
      })
    )
    
    ;; Update patterns
    (map-set developer-patterns
      { developer: owner }
      (merge patterns {
        total-procrastinations: (+ (get total-procrastinations patterns) u1),
        chore-threshold-reached: (>= (+ (get total-procrastinations patterns) u1) procrastination-threshold)
      })
    )
    
    (ok true)
  )
)

;; Private helper functions

;; Calculate new rolling average
(define-private (calculate-new-average (current-avg uint) (count uint) (new-value uint))
  (if (is-eq count u0)
    new-value
    (/ (+ (* current-avg count) new-value) (+ count u1))
  )
)

;; Calculate chore risk level
(define-private (calculate-chore-risk-level (enthusiasm uint) (patterns (tuple (total-projects uint) (active-projects uint) (abandoned-projects uint) (average-enthusiasm uint) (context-switches uint) (total-procrastinations uint) (chore-threshold-reached bool))))
  (if (<= enthusiasm enthusiasm-critical)
    "critical"
    (if (<= enthusiasm enthusiasm-warning)
      "warning"
      "healthy"
    )
  )
)

;; Get recommendation based on metrics
(define-private (get-recommendation 
  (metrics (tuple (obligation-score uint) (enjoyment-score uint) (ratio uint) (last-updated uint)))
  (patterns (tuple (total-projects uint) (active-projects uint) (abandoned-projects uint) (average-enthusiasm uint) (context-switches uint) (total-procrastinations uint) (chore-threshold-reached bool))))
  (if (>= (get ratio metrics) abandonment-risk-threshold)
    "Consider taking a break or abandoning low-value projects"
    (if (>= (get total-procrastinations patterns) procrastination-threshold)
      "High procrastination detected - reassess project priorities"
      "Continue monitoring - patterns are within normal range"
    )
  )
)

;; Update obligation vs enjoyment metrics
(define-private (update-obligation-metrics (developer principal) (enthusiasm uint))
  (let (
    (current (default-to
      { obligation-score: u50, enjoyment-score: u50, ratio: u100, last-updated: u0 }
      (get-obligation-metrics developer)))
  )
    (map-set obligation-metrics
      { developer: developer }
      {
        obligation-score: (if (<= enthusiasm enthusiasm-warning) 
                           (+ (get obligation-score current) u5)
                           (get obligation-score current)),
        enjoyment-score: (if (>= enthusiasm enthusiasm-healthy)
                          (+ (get enjoyment-score current) u5)
                          (get enjoyment-score current)),
        ratio: (if (> (get enjoyment-score current) u0)
                 (/ (* (get obligation-score current) u100) (get enjoyment-score current))
                 u100),
        last-updated: stacks-block-height
      }
    )
  )
)

;; title: passion-project-becomes-chore-threshold
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

