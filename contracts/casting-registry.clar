;; CastNet - On-Chain Film Casting Registry
;; Verified audition records and talent management system

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_STATUS (err u103))
(define-constant ERR_INVALID_PARAMS (err u104))
(define-constant ERR_PRODUCTION_INACTIVE (err u105))
(define-constant ERR_TALENT_NOT_REGISTERED (err u106))
(define-constant ERR_ROLE_NOT_AVAILABLE (err u107))

;; Status codes
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_INACTIVE u2)
(define-constant STATUS_COMPLETED u3)
(define-constant STATUS_CANCELLED u4)

;; Audition status codes
(define-constant AUDITION_SCHEDULED u10)
(define-constant AUDITION_COMPLETED u11)
(define-constant AUDITION_CALLBACK u12)
(define-constant AUDITION_REJECTED u13)
(define-constant AUDITION_ACCEPTED u14)
(define-constant AUDITION_CANCELLED u15)

;; Data Variables
(define-data-var talent-counter uint u0)
(define-data-var production-counter uint u0)
(define-data-var role-counter uint u0)
(define-data-var audition-counter uint u0)
(define-data-var casting-counter uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Talent profiles
(define-map talent-profiles
  principal
  {
    talent-id: uint,
    name: (string-ascii 100),
    specialization: (string-ascii 50),
    experience-level: uint,
    registration-date: uint,
    total-auditions: uint,
    total-castings: uint,
    reputation-score: uint,
    status: uint,
    portfolio-hash: (string-ascii 64)
  }
)

;; Production registry
(define-map productions
  uint
  {
    production-id: uint,
    title: (string-ascii 100),
    production-type: (string-ascii 30),
    director: principal,
    casting-director: principal,
    start-date: uint,
    end-date: uint,
    status: uint,
    total-roles: uint,
    filled-roles: uint,
    budget-category: uint,
    created-at: uint
  }
)

;; Role definitions
(define-map roles
  uint
  {
    role-id: uint,
    production-id: uint,
    role-name: (string-ascii 100),
    role-type: (string-ascii 30),
    description: (string-ascii 200),
    requirements: (string-ascii 150),
    compensation-range: uint,
    shooting-days: uint,
    audition-deadline: uint,
    status: uint,
    filled-by: (optional principal),
    created-at: uint
  }
)

;; Audition records
(define-map auditions
  uint
  {
    audition-id: uint,
    talent: principal,
    role-id: uint,
    production-id: uint,
    scheduled-date: uint,
    completed-date: (optional uint),
    audition-type: (string-ascii 30),
    status: uint,
    casting-notes-hash: (string-ascii 64),
    callback-count: uint,
    submitted-at: uint
  }
)

;; Casting confirmations
(define-map castings
  uint
  {
    casting-id: uint,
    talent: principal,
    role-id: uint,
    production-id: uint,
    contract-start: uint,
    contract-end: uint,
    compensation-amount: uint,
    contract-hash: (string-ascii 64),
    confirmed-at: uint,
    completed: bool,
    performance-rating: (optional uint)
  }
)

;; Talent audition history tracking
(define-map talent-audition-history
  { talent: principal, index: uint }
  uint
)

;; Production audition tracking
(define-map production-audition-history
  { production-id: uint, index: uint }
  uint
)

;; Role applicants tracking
(define-map role-applicants
  { role-id: uint, index: uint }
  principal
)

;; Administrative functions

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Talent management functions

(define-public (register-talent (name (string-ascii 100)) (specialization (string-ascii 50)) (experience-level uint) (portfolio-hash (string-ascii 64)))
  (let
    (
      (new-talent-id (+ (var-get talent-counter) u1))
      (existing-profile (map-get? talent-profiles tx-sender))
    )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-none existing-profile) ERR_ALREADY_EXISTS)
    (asserts! (> (len name) u0) ERR_INVALID_PARAMS)
    (asserts! (> (len specialization) u0) ERR_INVALID_PARAMS)
    
    (map-set talent-profiles tx-sender {
      talent-id: new-talent-id,
      name: name,
      specialization: specialization,
      experience-level: experience-level,
      registration-date: stacks-block-height,
      total-auditions: u0,
      total-castings: u0,
      reputation-score: u50,
      status: STATUS_ACTIVE,
      portfolio-hash: portfolio-hash
    })
    
    (var-set talent-counter new-talent-id)
    (ok new-talent-id)
  )
)

(define-public (update-talent-profile (specialization (string-ascii 50)) (experience-level uint) (portfolio-hash (string-ascii 64)))
  (let
    (
      (profile (unwrap! (map-get? talent-profiles tx-sender) ERR_NOT_FOUND))
    )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    
    (map-set talent-profiles tx-sender (merge profile {
      specialization: specialization,
      experience-level: experience-level,
      portfolio-hash: portfolio-hash
    }))
    
    (ok true)
  )
)

(define-public (deactivate-talent-profile)
  (let
    (
      (profile (unwrap! (map-get? talent-profiles tx-sender) ERR_NOT_FOUND))
    )
    (map-set talent-profiles tx-sender (merge profile {
      status: STATUS_INACTIVE
    }))
    
    (ok true)
  )
)

(define-public (reactivate-talent-profile)
  (let
    (
      (profile (unwrap! (map-get? talent-profiles tx-sender) ERR_NOT_FOUND))
    )
    (map-set talent-profiles tx-sender (merge profile {
      status: STATUS_ACTIVE
    }))
    
    (ok true)
  )
)

;; Production management functions

(define-public (register-production 
    (title (string-ascii 100)) 
    (production-type (string-ascii 30)) 
    (casting-director principal)
    (start-date uint)
    (end-date uint)
    (budget-category uint)
  )
  (let
    (
      (new-production-id (+ (var-get production-counter) u1))
    )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (> (len title) u0) ERR_INVALID_PARAMS)
    (asserts! (> end-date start-date) ERR_INVALID_PARAMS)
    
    (map-set productions new-production-id {
      production-id: new-production-id,
      title: title,
      production-type: production-type,
      director: tx-sender,
      casting-director: casting-director,
      start-date: start-date,
      end-date: end-date,
      status: STATUS_ACTIVE,
      total-roles: u0,
      filled-roles: u0,
      budget-category: budget-category,
      created-at: stacks-block-height
    })
    
    (var-set production-counter new-production-id)
    (ok new-production-id)
  )
)

(define-public (update-production-status (production-id uint) (new-status uint))
  (let
    (
      (production (unwrap! (map-get? productions production-id) ERR_NOT_FOUND))
    )
    (asserts! (or (is-eq tx-sender (get director production)) (is-eq tx-sender (get casting-director production))) ERR_UNAUTHORIZED)
    (asserts! (or (is-eq new-status STATUS_ACTIVE) (is-eq new-status STATUS_INACTIVE) (is-eq new-status STATUS_COMPLETED) (is-eq new-status STATUS_CANCELLED)) ERR_INVALID_STATUS)
    
    (map-set productions production-id (merge production {
      status: new-status
    }))
    
    (ok true)
  )
)

;; Role management functions

(define-public (create-role
    (production-id uint)
    (role-name (string-ascii 100))
    (role-type (string-ascii 30))
    (description (string-ascii 200))
    (requirements (string-ascii 150))
    (compensation-range uint)
    (shooting-days uint)
    (audition-deadline uint)
  )
  (let
    (
      (new-role-id (+ (var-get role-counter) u1))
      (production (unwrap! (map-get? productions production-id) ERR_NOT_FOUND))
    )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (or (is-eq tx-sender (get director production)) (is-eq tx-sender (get casting-director production))) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status production) STATUS_ACTIVE) ERR_PRODUCTION_INACTIVE)
    (asserts! (> (len role-name) u0) ERR_INVALID_PARAMS)
    
    (map-set roles new-role-id {
      role-id: new-role-id,
      production-id: production-id,
      role-name: role-name,
      role-type: role-type,
      description: description,
      requirements: requirements,
      compensation-range: compensation-range,
      shooting-days: shooting-days,
      audition-deadline: audition-deadline,
      status: STATUS_ACTIVE,
      filled-by: none,
      created-at: stacks-block-height
    })
    
    (map-set productions production-id (merge production {
      total-roles: (+ (get total-roles production) u1)
    }))
    
    (var-set role-counter new-role-id)
    (ok new-role-id)
  )
)

(define-public (update-role-status (role-id uint) (new-status uint))
  (let
    (
      (role (unwrap! (map-get? roles role-id) ERR_NOT_FOUND))
      (production (unwrap! (map-get? productions (get production-id role)) ERR_NOT_FOUND))
    )
    (asserts! (or (is-eq tx-sender (get director production)) (is-eq tx-sender (get casting-director production))) ERR_UNAUTHORIZED)
    
    (map-set roles role-id (merge role {
      status: new-status
    }))
    
    (ok true)
  )
)

;; Audition management functions

(define-public (submit-audition
    (role-id uint)
    (scheduled-date uint)
    (audition-type (string-ascii 30))
  )
  (let
    (
      (new-audition-id (+ (var-get audition-counter) u1))
      (role (unwrap! (map-get? roles role-id) ERR_NOT_FOUND))
      (production (unwrap! (map-get? productions (get production-id role)) ERR_NOT_FOUND))
      (talent-profile (unwrap! (map-get? talent-profiles tx-sender) ERR_TALENT_NOT_REGISTERED))
    )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status role) STATUS_ACTIVE) ERR_ROLE_NOT_AVAILABLE)
    (asserts! (is-eq (get status production) STATUS_ACTIVE) ERR_PRODUCTION_INACTIVE)
    (asserts! (is-eq (get status talent-profile) STATUS_ACTIVE) ERR_UNAUTHORIZED)
    (asserts! (is-none (get filled-by role)) ERR_ROLE_NOT_AVAILABLE)
    
    (map-set auditions new-audition-id {
      audition-id: new-audition-id,
      talent: tx-sender,
      role-id: role-id,
      production-id: (get production-id role),
      scheduled-date: scheduled-date,
      completed-date: none,
      audition-type: audition-type,
      status: AUDITION_SCHEDULED,
      casting-notes-hash: "",
      callback-count: u0,
      submitted-at: stacks-block-height
    })
    
    (map-set talent-profiles tx-sender (merge talent-profile {
      total-auditions: (+ (get total-auditions talent-profile) u1)
    }))
    
    (map-set talent-audition-history
      { talent: tx-sender, index: (get total-auditions talent-profile) }
      new-audition-id
    )
    
    (var-set audition-counter new-audition-id)
    (ok new-audition-id)
  )
)

(define-public (update-audition-status
    (audition-id uint)
    (new-status uint)
    (notes-hash (string-ascii 64))
  )
  (let
    (
      (audition (unwrap! (map-get? auditions audition-id) ERR_NOT_FOUND))
      (production (unwrap! (map-get? productions (get production-id audition)) ERR_NOT_FOUND))
    )
    (asserts! (or (is-eq tx-sender (get director production)) (is-eq tx-sender (get casting-director production))) ERR_UNAUTHORIZED)
    
    (map-set auditions audition-id (merge audition {
      status: new-status,
      casting-notes-hash: notes-hash,
      completed-date: (if (or (is-eq new-status AUDITION_COMPLETED) (is-eq new-status AUDITION_REJECTED) (is-eq new-status AUDITION_ACCEPTED)) (some stacks-block-height) none)
    }))
    
    (ok true)
  )
)

(define-public (request-callback (audition-id uint) (new-scheduled-date uint))
  (let
    (
      (audition (unwrap! (map-get? auditions audition-id) ERR_NOT_FOUND))
      (production (unwrap! (map-get? productions (get production-id audition)) ERR_NOT_FOUND))
    )
    (asserts! (or (is-eq tx-sender (get director production)) (is-eq tx-sender (get casting-director production))) ERR_UNAUTHORIZED)
    
    (map-set auditions audition-id (merge audition {
      status: AUDITION_CALLBACK,
      scheduled-date: new-scheduled-date,
      callback-count: (+ (get callback-count audition) u1)
    }))
    
    (ok true)
  )
)

;; Casting confirmation functions

(define-public (confirm-casting
    (audition-id uint)
    (contract-start uint)
    (contract-end uint)
    (compensation-amount uint)
    (contract-hash (string-ascii 64))
  )
  (let
    (
      (new-casting-id (+ (var-get casting-counter) u1))
      (audition (unwrap! (map-get? auditions audition-id) ERR_NOT_FOUND))
      (role (unwrap! (map-get? roles (get role-id audition)) ERR_NOT_FOUND))
      (production (unwrap! (map-get? productions (get production-id audition)) ERR_NOT_FOUND))
      (talent-profile (unwrap! (map-get? talent-profiles (get talent audition)) ERR_NOT_FOUND))
    )
    (asserts! (or (is-eq tx-sender (get director production)) (is-eq tx-sender (get casting-director production))) ERR_UNAUTHORIZED)
    (asserts! (is-none (get filled-by role)) ERR_ROLE_NOT_AVAILABLE)
    (asserts! (> contract-end contract-start) ERR_INVALID_PARAMS)
    
    (map-set castings new-casting-id {
      casting-id: new-casting-id,
      talent: (get talent audition),
      role-id: (get role-id audition),
      production-id: (get production-id audition),
      contract-start: contract-start,
      contract-end: contract-end,
      compensation-amount: compensation-amount,
      contract-hash: contract-hash,
      confirmed-at: stacks-block-height,
      completed: false,
      performance-rating: none
    })
    
    (map-set auditions audition-id (merge audition {
      status: AUDITION_ACCEPTED
    }))
    
    (map-set roles (get role-id audition) (merge role {
      filled-by: (some (get talent audition)),
      status: STATUS_COMPLETED
    }))
    
    (map-set productions (get production-id audition) (merge production {
      filled-roles: (+ (get filled-roles production) u1)
    }))
    
    (map-set talent-profiles (get talent audition) (merge talent-profile {
      total-castings: (+ (get total-castings talent-profile) u1)
    }))
    
    (var-set casting-counter new-casting-id)
    (ok new-casting-id)
  )
)

(define-public (complete-casting (casting-id uint) (performance-rating uint))
  (let
    (
      (casting (unwrap! (map-get? castings casting-id) ERR_NOT_FOUND))
      (production (unwrap! (map-get? productions (get production-id casting)) ERR_NOT_FOUND))
      (talent-profile (unwrap! (map-get? talent-profiles (get talent casting)) ERR_NOT_FOUND))
    )
    (asserts! (or (is-eq tx-sender (get director production)) (is-eq tx-sender (get casting-director production))) ERR_UNAUTHORIZED)
    (asserts! (<= performance-rating u100) ERR_INVALID_PARAMS)
    
    (map-set castings casting-id (merge casting {
      completed: true,
      performance-rating: (some performance-rating)
    }))
    
    (let
      (
        (current-score (get reputation-score talent-profile))
        (new-score (/ (+ (* current-score u9) performance-rating) u10))
      )
      (map-set talent-profiles (get talent casting) (merge talent-profile {
        reputation-score: new-score
      }))
    )
    
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-talent-profile (talent principal))
  (map-get? talent-profiles talent)
)

(define-read-only (get-production (production-id uint))
  (map-get? productions production-id)
)

(define-read-only (get-role (role-id uint))
  (map-get? roles role-id)
)

(define-read-only (get-audition (audition-id uint))
  (map-get? auditions audition-id)
)

(define-read-only (get-casting (casting-id uint))
  (map-get? castings casting-id)
)

(define-read-only (get-talent-counter)
  (ok (var-get talent-counter))
)

(define-read-only (get-production-counter)
  (ok (var-get production-counter))
)

(define-read-only (get-role-counter)
  (ok (var-get role-counter))
)

(define-read-only (get-audition-counter)
  (ok (var-get audition-counter))
)

(define-read-only (get-casting-counter)
  (ok (var-get casting-counter))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-talent-audition (talent principal) (index uint))
  (map-get? talent-audition-history { talent: talent, index: index })
)

(define-read-only (get-contract-owner)
  (ok CONTRACT_OWNER)
)

;; title: casting-registry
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

