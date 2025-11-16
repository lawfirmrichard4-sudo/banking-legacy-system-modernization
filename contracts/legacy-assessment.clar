
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u1))
(define-constant err-invalid-phase (err u2))
(define-constant err-system-not-found (err u3))

(define-data-var assessment-id-counter uint u0)

(define-map systems
  { system-id: uint }
  {
    name: (string-ascii 256),
    owner: principal,
    phase: (string-ascii 32),
    compliance-score: uint,
    migration-readiness: uint,
    risk-level: (string-ascii 32),
    created-at: uint,
    last-updated: uint
  }
)

(define-map system-metrics
  { system-id: uint, metric-name: (string-ascii 128) }
  { value: uint, recorded-at: uint }
)

(define-map migration-phases
  { system-id: uint }
  {
    assessment-complete: bool,
    architecture-designed: bool,
    data-converted: bool,
    implementation-started: bool
  }
)

(define-public (register-system (name (string-ascii 256)))
  (let
    (
      (new-id (+ (var-get assessment-id-counter) u1))
      (caller tx-sender)
    )
    (map-set systems
      { system-id: new-id }
      {
        name: name,
        owner: caller,
        phase: "assessment",
        compliance-score: u0,
        migration-readiness: u0,
        risk-level: "unknown",
        created-at: u0,
        last-updated: u0
      }
    )
    (map-set migration-phases
      { system-id: new-id }
      {
        assessment-complete: false,
        architecture-designed: false,
        data-converted: false,
        implementation-started: false
      }
    )
    (var-set assessment-id-counter new-id)
    (ok new-id)
  )
)

(define-public (update-compliance-score (system-id uint) (score uint))
  (let ((system (map-get? systems { system-id: system-id })))
    (match system
      system-data
        (if (is-eq (get owner system-data) tx-sender)
          (begin
            (map-set systems
              { system-id: system-id }
              (merge system-data
                {
                  compliance-score: score,
                  last-updated: u0
                }
              )
            )
            (ok true)
          )
          err-unauthorized
        )
      err-system-not-found
    )
  )
)

(define-public (record-migration-metric (system-id uint) (metric-name (string-ascii 128)) (value uint))
  (let ((system (map-get? systems { system-id: system-id })))
    (match system
      system-data
        (if (is-eq (get owner system-data) tx-sender)
          (begin
            (map-set system-metrics
              { system-id: system-id, metric-name: metric-name }
              { value: value, recorded-at: u0 }
            )
            (ok true)
          )
          err-unauthorized
        )
      err-system-not-found
    )
  )
)

(define-public (advance-phase (system-id uint) (new-phase (string-ascii 32)))
  (let ((system (map-get? systems { system-id: system-id })))
    (match system
      system-data
        (if (is-eq (get owner system-data) tx-sender)
          (begin
            (map-set systems
              { system-id: system-id }
              (merge system-data
                {
                  phase: new-phase,
                  last-updated: u0
                }
              )
            )
            (ok true)
          )
          err-unauthorized
        )
      err-system-not-found
    )
  )
)

(define-public (set-risk-level (system-id uint) (risk (string-ascii 32)))
  (let ((system (map-get? systems { system-id: system-id })))
    (match system
      system-data
        (if (is-eq (get owner system-data) tx-sender)
          (begin
            (map-set systems
              { system-id: system-id }
              (merge system-data
                {
                  risk-level: risk,
                  last-updated: u0
                }
              )
            )
            (ok true)
          )
          err-unauthorized
        )
      err-system-not-found
    )
  )
)

(define-public (mark-phase-complete (system-id uint) (phase-name (string-ascii 32)))
  (let
    (
      (system (map-get? systems { system-id: system-id }))
      (phases (map-get? migration-phases { system-id: system-id }))
    )
    (match system
      system-data
        (if (is-eq (get owner system-data) tx-sender)
          (match phases
            phase-data
              (begin
                (if (is-eq phase-name "assessment")
                  (map-set migration-phases
                    { system-id: system-id }
                    (merge phase-data { assessment-complete: true })
                  )
                  (if (is-eq phase-name "architecture")
                    (map-set migration-phases
                      { system-id: system-id }
                      (merge phase-data { architecture-designed: true })
                    )
                    (if (is-eq phase-name "data-conversion")
                      (map-set migration-phases
                        { system-id: system-id }
                        (merge phase-data { data-converted: true })
                      )
                      (map-set migration-phases
                        { system-id: system-id }
                        (merge phase-data { implementation-started: true })
                      )
                    )
                  )
                )
                (ok true)
              )
            err-invalid-phase
          )
          err-unauthorized
        )
      err-system-not-found
    )
  )
)

(define-read-only (get-system-details (system-id uint))
  (map-get? systems { system-id: system-id })
)

(define-read-only (get-system-metric (system-id uint) (metric-name (string-ascii 128)))
  (map-get? system-metrics { system-id: system-id, metric-name: metric-name })
)

(define-read-only (get-migration-phases (system-id uint))
  (map-get? migration-phases { system-id: system-id })
)

(define-read-only (get-total-assessments)
  (var-get assessment-id-counter)
)

