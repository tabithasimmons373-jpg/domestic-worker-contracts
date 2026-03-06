;; Domestic Worker Agreement Contract
;; Manages employment agreements, work hours, payments, and leave days

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-invalid-hours (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-invalid-leave-days (err u108))
(define-constant err-payment-failed (err u109))
(define-constant err-invalid-date (err u110))

;; Agreement status constants
(define-constant status-draft u0)
(define-constant status-active u1)
(define-constant status-suspended u2)
(define-constant status-terminated u3)

;; Leave type constants
(define-constant leave-type-annual u1)
(define-constant leave-type-sick u2)
(define-constant leave-type-unpaid u3)

;; Work log status constants
(define-constant log-status-pending u0)
(define-constant log-status-approved u1)
(define-constant log-status-disputed u2)

;; Data Variables
(define-data-var agreement-nonce uint u0)
(define-data-var work-log-nonce uint u0)
(define-data-var leave-request-nonce uint u0)
(define-data-var payment-nonce uint u0)
(define-data-var dispute-nonce uint u0)

;; Data Maps
(define-map agreements
  uint
  {
    employer: principal,
    worker: principal,
    hourly-wage: uint,
    standard-hours-per-day: uint,
    standard-days-per-week: uint,
    annual-leave-days: uint,
    sick-leave-days: uint,
    status: uint,
    start-date: uint,
    end-date: (optional uint),
    created-at: uint
  }
)

(define-map work-logs
  uint
  {
    agreement-id: uint,
    worker: principal,
    work-date: uint,
    hours-worked: uint,
    overtime-hours: uint,
    status: uint,
    logged-at: uint,
    approved-by: (optional principal)
  }
)

(define-map leave-balances
  { agreement-id: uint }
  {
    annual-remaining: uint,
    sick-remaining: uint,
    unpaid-taken: uint
  }
)

(define-map leave-requests
  uint
  {
    agreement-id: uint,
    worker: principal,
    leave-type: uint,
    start-date: uint,
    end-date: uint,
    days-requested: uint,
    approved: bool,
    processed: bool,
    requested-at: uint
  }
)

(define-map payment-records
  uint
  {
    agreement-id: uint,
    worker: principal,
    amount: uint,
    hours-paid: uint,
    payment-date: uint,
    paid-by: principal
  }
)

(define-map dispute-records
  uint
  {
    agreement-id: uint,
    raised-by: principal,
    dispute-type: (string-ascii 50),
    description: (string-utf8 500),
    resolved: bool,
    resolution: (optional (string-utf8 500)),
    raised-at: uint,
    resolved-at: (optional uint)
  }
)

(define-map agreement-work-logs
  { agreement-id: uint, log-index: uint }
  uint
)

(define-map agreement-log-count
  uint
  uint
)

;; Private Functions
(define-private (is-employer (agreement-id uint) (caller principal))
  (match (map-get? agreements agreement-id)
    agreement (is-eq (get employer agreement) caller)
    false
  )
)

(define-private (is-worker (agreement-id uint) (caller principal))
  (match (map-get? agreements agreement-id)
    agreement (is-eq (get worker agreement) caller)
    false
  )
)

(define-private (is-agreement-active (agreement-id uint))
  (match (map-get? agreements agreement-id)
    agreement (is-eq (get status agreement) status-active)
    false
  )
)

;; Public Functions

;; Create a new employment agreement
(define-public (create-agreement
    (worker principal)
    (hourly-wage uint)
    (standard-hours-per-day uint)
    (standard-days-per-week uint)
    (annual-leave-days uint)
    (sick-leave-days uint)
    (start-date uint))
  (let
    (
      (agreement-id (+ (var-get agreement-nonce) u1))
    )
    (asserts! (> hourly-wage u0) err-invalid-amount)
    (asserts! (and (> standard-hours-per-day u0) (<= standard-hours-per-day u24)) err-invalid-hours)
    (asserts! (and (> standard-days-per-week u0) (<= standard-days-per-week u7)) err-invalid-hours)
    (asserts! (> start-date u0) err-invalid-date)
    
    (map-set agreements agreement-id {
      employer: tx-sender,
      worker: worker,
      hourly-wage: hourly-wage,
      standard-hours-per-day: standard-hours-per-day,
      standard-days-per-week: standard-days-per-week,
      annual-leave-days: annual-leave-days,
      sick-leave-days: sick-leave-days,
      status: status-active,
      start-date: start-date,
      end-date: none,
      created-at: stacks-block-height
    })
    
    (map-set leave-balances { agreement-id: agreement-id } {
      annual-remaining: annual-leave-days,
      sick-remaining: sick-leave-days,
      unpaid-taken: u0
    })
    
    (map-set agreement-log-count agreement-id u0)
    (var-set agreement-nonce agreement-id)
    (ok agreement-id)
  )
)

;; Log work hours for a specific date
(define-public (log-work-hours
    (agreement-id uint)
    (work-date uint)
    (hours-worked uint)
    (overtime-hours uint))
  (let
    (
      (log-id (+ (var-get work-log-nonce) u1))
      (log-count (default-to u0 (map-get? agreement-log-count agreement-id)))
    )
    (asserts! (is-worker agreement-id tx-sender) err-unauthorized)
    (asserts! (is-agreement-active agreement-id) err-invalid-status)
    (asserts! (and (> hours-worked u0) (<= (+ hours-worked overtime-hours) u24)) err-invalid-hours)
    (asserts! (> work-date u0) err-invalid-date)
    
    (map-set work-logs log-id {
      agreement-id: agreement-id,
      worker: tx-sender,
      work-date: work-date,
      hours-worked: hours-worked,
      overtime-hours: overtime-hours,
      status: log-status-pending,
      logged-at: stacks-block-height,
      approved-by: none
    })
    
    (map-set agreement-work-logs { agreement-id: agreement-id, log-index: log-count } log-id)
    (map-set agreement-log-count agreement-id (+ log-count u1))
    (var-set work-log-nonce log-id)
    (ok log-id)
  )
)

;; Approve work hours
(define-public (approve-work-hours (log-id uint))
  (let
    (
      (work-log (unwrap! (map-get? work-logs log-id) err-not-found))
      (agreement-id (get agreement-id work-log))
    )
    (asserts! (is-employer agreement-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status work-log) log-status-pending) err-invalid-status)
    
    (map-set work-logs log-id
      (merge work-log {
        status: log-status-approved,
        approved-by: (some tx-sender)
      })
    )
    (ok true)
  )
)

;; Calculate wages for approved hours
(define-read-only (calculate-wages (agreement-id uint) (from-log-id uint) (to-log-id uint))
  (let
    (
      (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
      (hourly-wage (get hourly-wage agreement))
    )
    (ok (calculate-total-approved-hours agreement-id from-log-id to-log-id hourly-wage))
  )
)

(define-private (calculate-total-approved-hours (agreement-id uint) (from-log uint) (to-log uint) (wage uint))
  (let
    (
      (total-hours (fold sum-approved-hours-range (list from-log to-log) u0))
    )
    (* total-hours wage)
  )
)

(define-private (sum-approved-hours-range (log-id uint) (sum uint))
  (match (map-get? work-logs log-id)
    work-log
      (if (is-eq (get status work-log) log-status-approved)
        (+ sum (+ (get hours-worked work-log) (get overtime-hours work-log)))
        sum
      )
    sum
  )
)

;; Process payment for approved work hours
(define-public (process-payment (agreement-id uint) (amount uint) (hours-paid uint))
  (let
    (
      (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
      (worker (get worker agreement))
      (payment-id (+ (var-get payment-nonce) u1))
    )
    (asserts! (is-employer agreement-id tx-sender) err-unauthorized)
    (asserts! (is-agreement-active agreement-id) err-invalid-status)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender worker))
    
    (map-set payment-records payment-id {
      agreement-id: agreement-id,
      worker: worker,
      amount: amount,
      hours-paid: hours-paid,
      payment-date: stacks-block-height,
      paid-by: tx-sender
    })
    
    (var-set payment-nonce payment-id)
    (ok payment-id)
  )
)

;; Request leave
(define-public (request-leave
    (agreement-id uint)
    (leave-type uint)
    (start-date uint)
    (end-date uint)
    (days-requested uint))
  (let
    (
      (request-id (+ (var-get leave-request-nonce) u1))
      (balance (unwrap! (map-get? leave-balances { agreement-id: agreement-id }) err-not-found))
    )
    (asserts! (is-worker agreement-id tx-sender) err-unauthorized)
    (asserts! (is-agreement-active agreement-id) err-invalid-status)
    (asserts! (> days-requested u0) err-invalid-leave-days)
    (asserts! (>= end-date start-date) err-invalid-date)
    
    ;; Check if sufficient leave balance for annual or sick leave
    (if (is-eq leave-type leave-type-annual)
      (asserts! (<= days-requested (get annual-remaining balance)) err-insufficient-balance)
      true
    )
    (if (is-eq leave-type leave-type-sick)
      (asserts! (<= days-requested (get sick-remaining balance)) err-insufficient-balance)
      true
    )
    
    (map-set leave-requests request-id {
      agreement-id: agreement-id,
      worker: tx-sender,
      leave-type: leave-type,
      start-date: start-date,
      end-date: end-date,
      days-requested: days-requested,
      approved: false,
      processed: false,
      requested-at: stacks-block-height
    })
    
    (var-set leave-request-nonce request-id)
    (ok request-id)
  )
)

;; Approve or reject leave request
(define-public (approve-leave (request-id uint) (approved bool))
  (let
    (
      (leave-request (unwrap! (map-get? leave-requests request-id) err-not-found))
      (agreement-id (get agreement-id leave-request))
      (balance (unwrap! (map-get? leave-balances { agreement-id: agreement-id }) err-not-found))
    )
    (asserts! (is-employer agreement-id tx-sender) err-unauthorized)
    (asserts! (not (get processed leave-request)) err-invalid-status)
    
    (map-set leave-requests request-id
      (merge leave-request {
        approved: approved,
        processed: true
      })
    )
    
    ;; Update leave balance if approved
    (if approved
      (if (is-eq (get leave-type leave-request) leave-type-annual)
        (map-set leave-balances { agreement-id: agreement-id }
          (merge balance {
            annual-remaining: (- (get annual-remaining balance) (get days-requested leave-request))
          })
        )
        (if (is-eq (get leave-type leave-request) leave-type-sick)
          (map-set leave-balances { agreement-id: agreement-id }
            (merge balance {
              sick-remaining: (- (get sick-remaining balance) (get days-requested leave-request))
            })
          )
          (map-set leave-balances { agreement-id: agreement-id }
            (merge balance {
              unpaid-taken: (+ (get unpaid-taken balance) (get days-requested leave-request))
            })
          )
        )
      )
      true
    )
    (ok true)
  )
)

;; Suspend agreement
(define-public (suspend-agreement (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
    )
    (asserts! (is-employer agreement-id tx-sender) err-unauthorized)
    (asserts! (is-agreement-active agreement-id) err-invalid-status)
    
    (map-set agreements agreement-id
      (merge agreement { status: status-suspended })
    )
    (ok true)
  )
)

;; Terminate agreement
(define-public (terminate-agreement (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
    )
    (asserts! (is-employer agreement-id tx-sender) err-unauthorized)
    
    (map-set agreements agreement-id
      (merge agreement {
        status: status-terminated,
        end-date: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

;; Log a dispute
(define-public (log-dispute
    (agreement-id uint)
    (dispute-type (string-ascii 50))
    (description (string-utf8 500)))
  (let
    (
      (dispute-id (+ (var-get dispute-nonce) u1))
      (agreement (unwrap! (map-get? agreements agreement-id) err-not-found))
    )
    (asserts! (or (is-employer agreement-id tx-sender) (is-worker agreement-id tx-sender)) err-unauthorized)
    
    (map-set dispute-records dispute-id {
      agreement-id: agreement-id,
      raised-by: tx-sender,
      dispute-type: dispute-type,
      description: description,
      resolved: false,
      resolution: none,
      raised-at: stacks-block-height,
      resolved-at: none
    })
    
    (var-set dispute-nonce dispute-id)
    (ok dispute-id)
  )
)

;; Resolve dispute
(define-public (resolve-dispute (dispute-id uint) (resolution (string-utf8 500)))
  (let
    (
      (dispute (unwrap! (map-get? dispute-records dispute-id) err-not-found))
      (agreement-id (get agreement-id dispute))
    )
    (asserts! (is-employer agreement-id tx-sender) err-unauthorized)
    (asserts! (not (get resolved dispute)) err-invalid-status)
    
    (map-set dispute-records dispute-id
      (merge dispute {
        resolved: true,
        resolution: (some resolution),
        resolved-at: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-agreement (agreement-id uint))
  (ok (map-get? agreements agreement-id))
)

(define-read-only (get-work-log (log-id uint))
  (ok (map-get? work-logs log-id))
)

(define-read-only (get-leave-balance (agreement-id uint))
  (ok (map-get? leave-balances { agreement-id: agreement-id }))
)

(define-read-only (get-leave-request (request-id uint))
  (ok (map-get? leave-requests request-id))
)

(define-read-only (get-payment-record (payment-id uint))
  (ok (map-get? payment-records payment-id))
)

(define-read-only (get-dispute (dispute-id uint))
  (ok (map-get? dispute-records dispute-id))
)

(define-read-only (get-agreement-log-count (agreement-id uint))
  (ok (default-to u0 (map-get? agreement-log-count agreement-id)))
)

(define-read-only (get-agreement-work-log (agreement-id uint) (log-index uint))
  (ok (map-get? agreement-work-logs { agreement-id: agreement-id, log-index: log-index }))
)

;; title: worker-agreement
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

