;; title: coal_mine_safety_compliance
;; version: 1.0.0
;; summary: Smart contract for Coal Mine Safety Compliance

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INSPECTION u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-inspections uint u0)

(define-map mines { mine-id: uint } { name: (string-ascii 100), location: (string-ascii 100), owner: principal, created-at: uint })
(define-map safety-inspections { inspection-id: uint } { mine-id: uint, inspector: principal, hazard-level: uint, violations-count: uint, passed: bool, timestamp: uint })
(define-map mine-compliance-status { mine-id: uint } { last-inspection-id: uint, compliance-score: uint, status: (string-ascii 20) })
(define-map workers-trained { mine-id: uint } { count: uint, last-training-date: uint })

(define-public (register-mine (mine-id uint) (name (string-ascii 100)) (location (string-ascii 100)))
  (let ((existing (map-get? mines { mine-id: mine-id })))
    (if (is-some existing)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set mines { mine-id: mine-id } { name: name, location: location, owner: tx-sender, created-at: burn-block-height })
        (ok true)
      )
    )
  )
)

(define-public (submit-inspection (inspection-id uint) (mine-id uint) (hazard-level uint) (violations-count uint) (passed bool))
  (let ((mine (map-get? mines { mine-id: mine-id })))
    (if (is-none mine)
      (err ERR-NOT-FOUND)
      (begin
        (map-set safety-inspections { inspection-id: inspection-id } { mine-id: mine-id, inspector: tx-sender, hazard-level: hazard-level, violations-count: violations-count, passed: passed, timestamp: burn-block-height })
        (var-set total-inspections (+ (var-get total-inspections) u1))
        (ok true)
      )
    )
  )
)

(define-public (update-compliance-status (mine-id uint) (compliance-score uint) (status (string-ascii 20)))
  (let ((mine (map-get? mines { mine-id: mine-id })))
    (if (is-none mine)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (var-get contract-owner)))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set mine-compliance-status { mine-id: mine-id } { last-inspection-id: (var-get total-inspections), compliance-score: compliance-score, status: status })
          (ok true)
        )
      )
    )
  )
)

(define-public (log-worker-training (mine-id uint) (trained-count uint))
  (let ((mine (map-get? mines { mine-id: mine-id })))
    (if (is-none mine)
      (err ERR-NOT-FOUND)
      (begin
        (map-set workers-trained { mine-id: mine-id } { count: trained-count, last-training-date: burn-block-height })
        (ok true)
      )
    )
  )
)

(define-public (revoke-compliance (mine-id uint))
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (let ((compliance (map-get? mine-compliance-status { mine-id: mine-id })))
      (if (is-none compliance)
        (err ERR-NOT-FOUND)
        (begin
          (map-set mine-compliance-status { mine-id: mine-id } { last-inspection-id: u0, compliance-score: u0, status: "revoked" })
          (ok true)
        )
      )
    )
  )
)

(define-read-only (get-mine-details (mine-id uint))
  (map-get? mines { mine-id: mine-id })
)

(define-read-only (get-inspection-record (inspection-id uint))
  (map-get? safety-inspections { inspection-id: inspection-id })
)

(define-read-only (get-compliance-status (mine-id uint))
  (map-get? mine-compliance-status { mine-id: mine-id })
)
