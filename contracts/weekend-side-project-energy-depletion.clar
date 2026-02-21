;; Weekend Side Project Energy Depletion Contract
;; Monitors coding enthusiasm decay before it's too late
;; Tracks when you'd rather do anything but look at code

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-energy (err u101))
(define-constant err-invalid-duration (err u102))
(define-constant err-session-not-found (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-score (err u105))

;; Energy level thresholds
(define-constant energy-critical u3)
(define-constant energy-warning u5)
(define-constant energy-healthy u7)

;; Session tracking thresholds
(define-constant burnout-session-threshold u5)
(define-constant recovery-time-threshold u7) ;; days

;; Data Variables
(define-data-var total-sessions uint u0)
(define-data-var global-average-energy uint u5)
(define-data-var total-developers uint u0)

;; Data Maps
;; Track individual coding sessions
(define-map coding-sessions
  { developer: principal, session-id: uint }
  {
    duration: uint,        ;; minutes
    energy-level: uint,    ;; 1-10 scale
    timestamp: uint,       ;; block height
    recovery-time: uint,   ;; days since last session
    session-type: (string-ascii 20)
  }
)

;; Track developer statistics
(define-map developer-stats
  { developer: principal }
  {
    total-sessions: uint,
    average-energy: uint,
    last-session-block: uint,
    consecutive-low-energy: uint,
    burnout-risk-score: uint,
    is-active: bool
  }
)

;; Track energy history for analysis
(define-map energy-history
  { developer: principal, week: uint }
  {
    average-energy: uint,
    session-count: uint,
    total-duration: uint
  }
)

;; Track recovery patterns
(define-map recovery-patterns
  { developer: principal }
  {
    average-recovery-days: uint,
    longest-break: uint,
    total-breaks: uint,
    last-recovery-duration: uint
  }
)

;; Read-only functions

;; Get session details
(define-read-only (get-session (developer principal) (session-id uint))
  (map-get? coding-sessions { developer: developer, session-id: session-id })
)

;; Get developer statistics
(define-read-only (get-developer-stats (developer principal))
  (map-get? developer-stats { developer: developer })
)

;; Calculate burnout risk level
(define-read-only (calculate-burnout-risk (developer principal))
  (let (
    (stats (unwrap! (get-developer-stats developer) (err u404)))
  )
    (ok {
      risk-score: (get burnout-risk-score stats),
      risk-level: (if (<= (get average-energy stats) energy-critical)
                    "critical"
                    (if (<= (get average-energy stats) energy-warning)
                      "warning"
                      "healthy")),
      consecutive-low: (get consecutive-low-energy stats),
      recommendation: (if (>= (get consecutive-low-energy stats) burnout-session-threshold)
                        "Take immediate break"
                        "Continue monitoring")
    })
  )
)

;; Get weekly energy trend
(define-read-only (get-weekly-trend (developer principal) (week uint))
  (map-get? energy-history { developer: developer, week: week })
)

;; Get recovery pattern
(define-read-only (get-recovery-pattern (developer principal))
  (map-get? recovery-patterns { developer: developer })
)

;; Check if developer is at risk
(define-read-only (is-at-burnout-risk (developer principal))
  (let (
    (stats (unwrap! (get-developer-stats developer) (ok false)))
  )
    (ok (or
      (<= (get average-energy stats) energy-warning)
      (>= (get consecutive-low-energy stats) burnout-session-threshold)
      (>= (get burnout-risk-score stats) u70)
    ))
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-sessions: (var-get total-sessions),
    total-developers: (var-get total-developers),
    average-energy: (var-get global-average-energy)
  })
)

;; Public functions

;; Record a coding session
(define-public (record-session (duration uint) (energy-level uint) (session-type (string-ascii 20)))
  (let (
    (developer tx-sender)
    (stats (default-to 
      { total-sessions: u0, average-energy: u5, last-session-block: u0, 
        consecutive-low-energy: u0, burnout-risk-score: u0, is-active: true }
      (get-developer-stats developer)))
    (session-id (+ (get total-sessions stats) u1))
    (current-block stacks-block-height)
    (recovery-days (/ (- current-block (get last-session-block stats)) u144)) ;; blocks per day
  )
    ;; Validate inputs
    (asserts! (and (>= energy-level u1) (<= energy-level u10)) err-invalid-energy)
    (asserts! (> duration u0) err-invalid-duration)
    
    ;; Record the session
    (map-set coding-sessions
      { developer: developer, session-id: session-id }
      {
        duration: duration,
        energy-level: energy-level,
        timestamp: current-block,
        recovery-time: recovery-days,
        session-type: session-type
      }
    )
    
    ;; Update statistics
    (let (
      (new-total (+ (get total-sessions stats) u1))
      (new-avg (/ (+ (* (get average-energy stats) (get total-sessions stats)) energy-level) new-total))
      (new-consecutive (if (<= energy-level energy-warning) 
                         (+ (get consecutive-low-energy stats) u1) 
                         u0))
      (risk-score (calculate-risk-score new-consecutive new-avg recovery-days))
    )
      (map-set developer-stats
        { developer: developer }
        {
          total-sessions: new-total,
          average-energy: new-avg,
          last-session-block: current-block,
          consecutive-low-energy: new-consecutive,
          burnout-risk-score: risk-score,
          is-active: true
        }
      )
      
      ;; Update recovery patterns
      (update-recovery-pattern developer recovery-days)
      
      ;; Update global stats
      (var-set total-sessions (+ (var-get total-sessions) u1))
      
      (ok session-id)
    )
  )
)

;; Private helper functions

;; Calculate comprehensive risk score
(define-private (calculate-risk-score (consecutive-low uint) (avg-energy uint) (recovery-days uint))
  (let (
    (consecutive-score (* consecutive-low u10))
    (energy-score (if (<= avg-energy energy-critical) u40
                    (if (<= avg-energy energy-warning) u20 u0)))
    (recovery-score (if (>= recovery-days recovery-time-threshold) u0 u20))
  )
    (if (> (+ consecutive-score energy-score recovery-score) u100)
      u100
      (+ consecutive-score energy-score recovery-score)
    )
  )
)

;; Update recovery pattern tracking
(define-private (update-recovery-pattern (developer principal) (recovery-days uint))
  (let (
    (pattern (default-to
      { average-recovery-days: u0, longest-break: u0, total-breaks: u0, last-recovery-duration: u0 }
      (get-recovery-pattern developer)))
  )
    (map-set recovery-patterns
      { developer: developer }
      {
        average-recovery-days: (/ (+ (* (get average-recovery-days pattern) (get total-breaks pattern)) recovery-days)
                                  (+ (get total-breaks pattern) u1)),
        longest-break: (if (> recovery-days (get longest-break pattern)) recovery-days (get longest-break pattern)),
        total-breaks: (+ (get total-breaks pattern) u1),
        last-recovery-duration: recovery-days
      }
    )
  )
)

;; Admin function to update energy threshold
(define-public (update-thresholds)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok true)
  )
)

;; title: weekend-side-project-energy-depletion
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

