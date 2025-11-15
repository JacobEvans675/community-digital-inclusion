;; Digital Equity Coordinator Smart Contract
;; Manages device distribution, digital literacy training, connectivity support, and skills assessment

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-quantity (err u105))
(define-constant err-invalid-input (err u106))
(define-constant err-not-completed (err u107))

;; Data Variables
(define-data-var next-device-id uint u1)
(define-data-var next-distribution-id uint u1)
(define-data-var next-training-id uint u1)
(define-data-var next-participant-id uint u1)
(define-data-var next-curriculum-id uint u1)
(define-data-var next-support-request-id uint u1)
(define-data-var next-assessment-id uint u1)
(define-data-var total-devices-distributed uint u0)
(define-data-var total-participants-trained uint u0)
(define-data-var total-support-requests uint u0)

;; Device Inventory Management
(define-map devices
  uint
  {
    device-type: (string-ascii 50),
    model: (string-ascii 100),
    condition: (string-ascii 20),
    total-quantity: uint,
    available-quantity: uint,
    distributed-quantity: uint,
    refurbished: bool,
    added-at: uint,
    last-updated: uint
  }
)

;; Device Distributions
(define-map distributions
  uint
  {
    device-id: uint,
    recipient: principal,
    recipient-name: (string-ascii 100),
    quantity: uint,
    distribution-date: uint,
    purpose: (string-ascii 200),
    status: (string-ascii 20),
    verified: bool,
    coordinator: principal
  }
)

;; Refurbishment Programs
(define-map refurbishment-batches
  uint
  {
    device-type: (string-ascii 50),
    quantity: uint,
    received-date: uint,
    completed-date: (optional uint),
    status: (string-ascii 20),
    technician: principal,
    quality-score: uint
  }
)

;; Training Programs
(define-map training-programs
  uint
  {
    program-name: (string-ascii 100),
    description: (string-ascii 300),
    curriculum-id: uint,
    instructor: principal,
    max-participants: uint,
    enrolled-count: uint,
    start-date: uint,
    end-date: uint,
    status: (string-ascii 20),
    certification-offered: bool
  }
)

;; Curriculum Development
(define-map curricula
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 300),
    skill-level: (string-ascii 20),
    duration-hours: uint,
    topics: (list 10 (string-ascii 50)),
    created-by: principal,
    created-at: uint,
    active: bool
  }
)

;; Participants
(define-map participants
  uint
  {
    address: principal,
    name: (string-ascii 100),
    enrolled-programs: (list 10 uint),
    completed-programs: (list 10 uint),
    skills-level: uint,
    certifications: (list 10 uint),
    join-date: uint,
    last-active: uint
  }
)

;; Participant address mapping
(define-map participant-addresses principal uint)

;; Training Enrollments
(define-map training-enrollments
  { participant-id: uint, training-id: uint }
  {
    enrolled-date: uint,
    completion-date: (optional uint),
    attendance-rate: uint,
    final-score: uint,
    status: (string-ascii 20),
    certified: bool
  }
)

;; Connectivity Support Requests
(define-map support-requests
  uint
  {
    requester: principal,
    request-type: (string-ascii 50),
    description: (string-ascii 300),
    priority: uint,
    status: (string-ascii 20),
    created-at: uint,
    assigned-to: (optional principal),
    resolved-at: (optional uint),
    resolution-notes: (string-ascii 300)
  }
)

;; ISP Coordination
(define-map isp-partnerships
  principal
  {
    isp-name: (string-ascii 100),
    service-areas: (list 5 (string-ascii 50)),
    subsidized-plans: uint,
    active: bool,
    partnership-date: uint
  }
)

;; Skills Assessments
(define-map skills-assessments
  uint
  {
    participant-id: uint,
    assessment-type: (string-ascii 50),
    skill-areas: (list 5 (string-ascii 50)),
    scores: (list 5 uint),
    overall-score: uint,
    assessment-date: uint,
    assessor: principal,
    certification-awarded: bool
  }
)

;; Skills Progression Tracking
(define-map skill-progression
  { participant-id: uint, skill-area: (string-ascii 50) }
  {
    initial-level: uint,
    current-level: uint,
    target-level: uint,
    assessments-taken: uint,
    last-assessed: uint
  }
)

;; Read-only functions

(define-read-only (get-device (device-id uint))
  (map-get? devices device-id)
)

(define-read-only (get-distribution (distribution-id uint))
  (map-get? distributions distribution-id)
)

(define-read-only (get-training-program (training-id uint))
  (map-get? training-programs training-id)
)

(define-read-only (get-curriculum (curriculum-id uint))
  (map-get? curricula curriculum-id)
)

(define-read-only (get-participant (participant-id uint))
  (map-get? participants participant-id)
)

(define-read-only (get-participant-by-address (address principal))
  (match (map-get? participant-addresses address)
    participant-id (map-get? participants participant-id)
    none
  )
)

(define-read-only (get-enrollment-status (participant-id uint) (training-id uint))
  (map-get? training-enrollments { participant-id: participant-id, training-id: training-id })
)

(define-read-only (get-support-request (request-id uint))
  (map-get? support-requests request-id)
)

(define-read-only (get-skills-assessment (assessment-id uint))
  (map-get? skills-assessments assessment-id)
)

(define-read-only (get-skill-progression (participant-id uint) (skill-area (string-ascii 50)))
  (map-get? skill-progression { participant-id: participant-id, skill-area: skill-area })
)

(define-read-only (get-statistics)
  {
    total-devices-distributed: (var-get total-devices-distributed),
    total-participants-trained: (var-get total-participants-trained),
    total-support-requests: (var-get total-support-requests),
    next-training-id: (var-get next-training-id)
  }
)

;; Public functions

;; Device Management
(define-public (add-device-inventory
  (device-type (string-ascii 50))
  (model (string-ascii 100))
  (condition (string-ascii 20))
  (quantity uint)
  (refurbished bool)
)
  (let
    (
      (device-id (var-get next-device-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> quantity u0) err-invalid-input)
    
    (map-set devices device-id
      {
        device-type: device-type,
        model: model,
        condition: condition,
        total-quantity: quantity,
        available-quantity: quantity,
        distributed-quantity: u0,
        refurbished: refurbished,
        added-at: burn-block-height,
        last-updated: burn-block-height
      }
    )
    
    (var-set next-device-id (+ device-id u1))
    (ok device-id)
  )
)

(define-public (distribute-device
  (device-id uint)
  (recipient principal)
  (recipient-name (string-ascii 100))
  (quantity uint)
  (purpose (string-ascii 200))
)
  (let
    (
      (distribution-id (var-get next-distribution-id))
      (device (unwrap! (map-get? devices device-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= quantity (get available-quantity device)) err-insufficient-quantity)
    
    (map-set devices device-id
      (merge device {
        available-quantity: (- (get available-quantity device) quantity),
        distributed-quantity: (+ (get distributed-quantity device) quantity),
        last-updated: burn-block-height
      })
    )
    
    (map-set distributions distribution-id
      {
        device-id: device-id,
        recipient: recipient,
        recipient-name: recipient-name,
        quantity: quantity,
        distribution-date: burn-block-height,
        purpose: purpose,
        status: "distributed",
        verified: false,
        coordinator: tx-sender
      }
    )
    
    (var-set next-distribution-id (+ distribution-id u1))
    (var-set total-devices-distributed (+ (var-get total-devices-distributed) quantity))
    
    (ok distribution-id)
  )
)

(define-public (verify-distribution (distribution-id uint))
  (let
    (
      (distribution (unwrap! (map-get? distributions distribution-id) err-not-found))
    )
    (asserts! 
      (or 
        (is-eq tx-sender (get recipient distribution))
        (is-eq tx-sender contract-owner)
      )
      err-unauthorized
    )
    
    (map-set distributions distribution-id
      (merge distribution { verified: true })
    )
    
    (ok true)
  )
)

;; Curriculum Development
(define-public (create-curriculum
  (title (string-ascii 100))
  (description (string-ascii 300))
  (skill-level (string-ascii 20))
  (duration uint)
  (topics (list 10 (string-ascii 50)))
)
  (let
    (
      (curriculum-id (var-get next-curriculum-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set curricula curriculum-id
      {
        title: title,
        description: description,
        skill-level: skill-level,
        duration-hours: duration,
        topics: topics,
        created-by: tx-sender,
        created-at: burn-block-height,
        active: true
      }
    )
    
    (var-set next-curriculum-id (+ curriculum-id u1))
    (ok curriculum-id)
  )
)

;; Training Program Management
(define-public (create-training-program
  (program-name (string-ascii 100))
  (description (string-ascii 300))
  (curriculum-id uint)
  (instructor principal)
  (max-participants uint)
  (start-date uint)
  (end-date uint)
)
  (let
    (
      (training-id (var-get next-training-id))
      (curriculum (unwrap! (map-get? curricula curriculum-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active curriculum) err-invalid-status)
    
    (map-set training-programs training-id
      {
        program-name: program-name,
        description: description,
        curriculum-id: curriculum-id,
        instructor: instructor,
        max-participants: max-participants,
        enrolled-count: u0,
        start-date: start-date,
        end-date: end-date,
        status: "open",
        certification-offered: true
      }
    )
    
    (var-set next-training-id (+ training-id u1))
    (ok training-id)
  )
)

;; Participant Management
(define-public (register-participant (name (string-ascii 100)))
  (let
    (
      (participant-id (var-get next-participant-id))
      (existing-id (map-get? participant-addresses tx-sender))
    )
    (asserts! (is-none existing-id) err-already-exists)
    
    (map-set participants participant-id
      {
        address: tx-sender,
        name: name,
        enrolled-programs: (list),
        completed-programs: (list),
        skills-level: u0,
        certifications: (list),
        join-date: burn-block-height,
        last-active: burn-block-height
      }
    )
    
    (map-set participant-addresses tx-sender participant-id)
    (var-set next-participant-id (+ participant-id u1))
    
    (ok participant-id)
  )
)

(define-public (enroll-in-training (training-id uint))
  (let
    (
      (participant-id (unwrap! (map-get? participant-addresses tx-sender) err-not-found))
      (participant (unwrap! (map-get? participants participant-id) err-not-found))
      (training (unwrap! (map-get? training-programs training-id) err-not-found))
    )
    (asserts! (is-eq (get status training) "open") err-invalid-status)
    (asserts! (< (get enrolled-count training) (get max-participants training)) err-invalid-status)
    
    (map-set training-enrollments
      { participant-id: participant-id, training-id: training-id }
      {
        enrolled-date: burn-block-height,
        completion-date: none,
        attendance-rate: u0,
        final-score: u0,
        status: "enrolled",
        certified: false
      }
    )
    
    (map-set training-programs training-id
      (merge training {
        enrolled-count: (+ (get enrolled-count training) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (complete-training (training-id uint) (attendance uint) (score uint))
  (let
    (
      (participant-id (unwrap! (map-get? participant-addresses tx-sender) err-not-found))
      (enrollment (unwrap! 
        (map-get? training-enrollments { participant-id: participant-id, training-id: training-id })
        err-not-found
      ))
      (training (unwrap! (map-get? training-programs training-id) err-not-found))
    )
    (asserts! (is-eq (get status enrollment) "enrolled") err-invalid-status)
    
    (map-set training-enrollments
      { participant-id: participant-id, training-id: training-id }
      (merge enrollment {
        completion-date: (some burn-block-height),
        attendance-rate: attendance,
        final-score: score,
        status: "completed",
        certified: (>= score u70)
      })
    )
    
    (var-set total-participants-trained (+ (var-get total-participants-trained) u1))
    
    (ok true)
  )
)

;; Connectivity Support
(define-public (create-support-request
  (request-type (string-ascii 50))
  (description (string-ascii 300))
  (priority uint)
)
  (let
    (
      (request-id (var-get next-support-request-id))
    )
    (asserts! (and (> priority u0) (<= priority u5)) err-invalid-input)
    
    (map-set support-requests request-id
      {
        requester: tx-sender,
        request-type: request-type,
        description: description,
        priority: priority,
        status: "open",
        created-at: burn-block-height,
        assigned-to: none,
        resolved-at: none,
        resolution-notes: ""
      }
    )
    
    (var-set next-support-request-id (+ request-id u1))
    (var-set total-support-requests (+ (var-get total-support-requests) u1))
    
    (ok request-id)
  )
)

(define-public (resolve-support-request (request-id uint) (notes (string-ascii 300)))
  (let
    (
      (request (unwrap! (map-get? support-requests request-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set support-requests request-id
      (merge request {
        status: "resolved",
        resolved-at: (some burn-block-height),
        resolution-notes: notes
      })
    )
    
    (ok true)
  )
)

;; Skills Assessment
(define-public (conduct-skills-assessment
  (participant-id uint)
  (assessment-type (string-ascii 50))
  (skill-areas (list 5 (string-ascii 50)))
  (scores (list 5 uint))
  (overall-score uint)
)
  (let
    (
      (assessment-id (var-get next-assessment-id))
      (participant (unwrap! (map-get? participants participant-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set skills-assessments assessment-id
      {
        participant-id: participant-id,
        assessment-type: assessment-type,
        skill-areas: skill-areas,
        scores: scores,
        overall-score: overall-score,
        assessment-date: burn-block-height,
        assessor: tx-sender,
        certification-awarded: (>= overall-score u75)
      }
    )
    
    (var-set next-assessment-id (+ assessment-id u1))
    
    (ok assessment-id)
  )
)

