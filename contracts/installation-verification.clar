
;; Installation Verification Smart Contract
;; Quality assurance platform for energy efficiency program installations
;; Manages inspections, performance testing, corrections, and certifications

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-INSTALLATION (err u101))
(define-constant ERR-INVALID-INSPECTION (err u102))
(define-constant ERR-ALREADY-CERTIFIED (err u103))
(define-constant ERR-INCOMPLETE-VERIFICATION (err u104))
(define-constant ERR-PERFORMANCE-FAILED (err u105))

;; data vars
(define-data-var total-installations uint u0)
(define-data-var total-inspections uint u0)

;; data maps
(define-map installations
  { installation-id: uint }
  {
    location: (string-ascii 256),
    installer: principal,
    installation-date: uint,
    status: (string-ascii 20),
    certified: bool
  }
)

(define-map inspections
  { inspection-id: uint }
  {
    installation-id: uint,
    inspector: principal,
    inspection-date: uint,
    compliance-score: uint,
    passed: bool
  }
)

(define-map performance-tests
  { installation-id: uint }
  {
    efficiency-rating: uint,
    energy-savings: uint,
    test-date: uint,
    passed: bool
  }
)

(define-map corrections
  { correction-id: uint }
  {
    installation-id: uint,
    issue-description: (string-ascii 256),
    status: (string-ascii 20),
    completion-date: uint
  }
)

(define-map certifications
  { installation-id: uint }
  {
    issue-date: uint,
    expiry-date: uint,
    verified-by: principal,
    certificate-hash: (string-ascii 100)
  }
)

;; public functions
(define-public (register-installation (location (string-ascii 256)))
  (begin
    (let ((installation-id (var-get total-installations)))
      (map-set installations
        { installation-id: installation-id }
        {
          location: location,
          installer: tx-sender,
          installation-date: u0,
          status: "registered",
          certified: false
        }
      )
      (var-set total-installations (+ installation-id u1))
      (ok installation-id)
    )
  )
)

(define-public (schedule-inspection (installation-id uint))
  (begin
    (asserts! (is-some (map-get? installations { installation-id: installation-id })) ERR-INVALID-INSTALLATION)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (let ((inspection-id (var-get total-inspections)))
      (map-set inspections
        { inspection-id: inspection-id }
        {
          installation-id: installation-id,
          inspector: tx-sender,
          inspection-date: u0,
          compliance-score: u0,
          passed: false
        }
      )
      (var-set total-inspections (+ inspection-id u1))
      (ok inspection-id)
    )
  )
)

(define-public (submit-inspection-results (installation-id uint) (compliance-score uint) (passed bool))
  (begin
    (asserts! (is-some (map-get? installations { installation-id: installation-id })) ERR-INVALID-INSTALLATION)
    (asserts! (and (>= compliance-score u0) (<= compliance-score u100)) ERR-INVALID-INSPECTION)
    (let ((current-inspection (map-get? inspections { inspection-id: installation-id })))
      (asserts! (is-some current-inspection) ERR-INVALID-INSPECTION)
      (map-set inspections
        { inspection-id: installation-id }
        {
          installation-id: installation-id,
          inspector: tx-sender,
          inspection-date: u0,
          compliance-score: compliance-score,
          passed: passed
        }
      )
      (ok true)
    )
  )
)

(define-public (record-performance-test (installation-id uint) (efficiency-rating uint) (energy-savings uint) (passed bool))
  (begin
    (asserts! (is-some (map-get? installations { installation-id: installation-id })) ERR-INVALID-INSTALLATION)
    (asserts! (and (>= efficiency-rating u0) (<= efficiency-rating u100)) ERR-PERFORMANCE-FAILED)
    (map-set performance-tests
      { installation-id: installation-id }
      {
        efficiency-rating: efficiency-rating,
        energy-savings: energy-savings,
        test-date: u0,
        passed: passed
      }
    )
    (ok true)
  )
)

(define-public (issue-certification (installation-id uint) (certificate-hash (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? installations { installation-id: installation-id })) ERR-INVALID-INSTALLATION)
    (asserts! (is-none (map-get? certifications { installation-id: installation-id })) ERR-ALREADY-CERTIFIED)
    (map-set certifications
      { installation-id: installation-id }
      {
        issue-date: u0,
        expiry-date: u31536000,
        verified-by: tx-sender,
        certificate-hash: certificate-hash
      }
    )
    (map-set installations
      { installation-id: installation-id }
      {
        location: (get location (unwrap-panic (map-get? installations { installation-id: installation-id }))),
        installer: (get installer (unwrap-panic (map-get? installations { installation-id: installation-id }))),
        installation-date: u0,
        status: "certified",
        certified: true
      }
    )
    (ok true)
  )
)

;; read only functions
(define-read-only (get-installation (installation-id uint))
  (map-get? installations { installation-id: installation-id })
)

(define-read-only (get-inspection (inspection-id uint))
  (map-get? inspections { inspection-id: inspection-id })
)

(define-read-only (get-performance-test (installation-id uint))
  (map-get? performance-tests { installation-id: installation-id })
)

(define-read-only (get-certification (installation-id uint))
  (map-get? certifications { installation-id: installation-id })
)

(define-read-only (get-total-installations)
  (var-get total-installations)
)

