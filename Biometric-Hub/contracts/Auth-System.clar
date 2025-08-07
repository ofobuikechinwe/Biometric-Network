;; Decentralized Biometric Security Gateway Smart Contract
;; Core on-chain functionality for identity verification with off-chain processing

;; PLATFORM CONFIGURATION CONSTANTS

(define-constant platform-administrator tx-sender)
(define-constant standard-verification-threshold u85)
(define-constant standard-failure-limit u5)
(define-constant template-lifecycle-duration u7776000)
(define-constant text-identifier-size-limit u64)
(define-constant biometric-classification-size-limit u20)
(define-constant cryptographic-hash-size u32)

;; SYSTEM ERROR DEFINITIONS

(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-PERMISSION-INSUFFICIENT (err u101))
(define-constant ERR-IDENTITY-MISSING (err u102))
(define-constant ERR-TEMPLATE-DUPLICATE (err u103))
(define-constant ERR-TEMPLATE-UNAVAILABLE (err u104))
(define-constant ERR-VERIFICATION-FAILED (err u106))
(define-constant ERR-DEVICE-UNTRUSTED (err u107))
(define-constant ERR-TEMPLATE-OUTDATED (err u109))
(define-constant ERR-IDENTITY-SUSPENDED (err u111))
(define-constant ERR-PARAMETER-SIZE-EXCEEDED (err u112))
(define-constant ERR-PARAMETER-VALUE-INVALID (err u113))

;; SYSTEM STATE CONTROLLERS

(define-data-var gateway-availability bool true)
(define-data-var verification-confidence-bar uint standard-verification-threshold)
(define-data-var failure-tolerance-limit uint standard-failure-limit)
(define-data-var template-expiration-timeframe uint template-lifecycle-duration)

;; CORE DATA REPOSITORIES

;; Identity Profile Repository
(define-map identity-profile-repository
  { identity-owner: principal }
  {
    account-operational-state: bool,
    profile-establishment-block: uint,
    suspension-expiry-block: uint,
    template-count: uint
  }
)

;; Biometric Template Registry (metadata only, no biometric data)
(define-map biometric-template-registry
  { identity-owner: principal, template-reference-code: (string-ascii 64) }
  {
    template-hash: (buff 32), ;; Hash of template for verification
    biometric-classification: (string-ascii 20),
    template-establishment-block: uint,
    template-operational-flag: bool
  }
)

;; Device Authorization Registry (device identity only)
(define-map device-authorization-registry
  { identity-owner: principal, device-identification-code: (string-ascii 64) }
  {
    device-hash: (buff 32), ;; Hash of device credentials
    device-enrollment-block: uint,
    device-authorization-status: bool
  }
)

;; Verification Results Log (results only, no sensitive data)
(define-map verification-results-log
  { log-entry-id: uint }
  {
    subject-identity: principal,
    verification-block: uint,
    verification-successful: bool,
    template-reference: (string-ascii 64),
    device-reference: (string-ascii 64)
  }
)

(define-data-var log-sequence uint u1)

;; UTILITY FUNCTIONS

(define-private (confirm-administrator-privileges)
  (is-eq tx-sender platform-administrator)
)

(define-private (validate-identity-operational-status (identity-owner principal))
  (match (map-get? identity-profile-repository { identity-owner: identity-owner })
    identity-record (get account-operational-state identity-record)
    false
  )
)

(define-private (evaluate-identity-suspension-status (identity-owner principal))
  (match (map-get? identity-profile-repository { identity-owner: identity-owner })
    identity-record (> (get suspension-expiry-block identity-record) burn-block-height)
    false
  )
)

(define-private (verify-text-parameter-constraints (text-parameter (string-ascii 64)) (size-constraint uint))
  (<= (len text-parameter) size-constraint)
)

(define-private (verify-classification-parameter-constraints (classification-parameter (string-ascii 20)) (size-constraint uint))
  (and 
    (<= (len classification-parameter) size-constraint)
    (> (len classification-parameter) u0)
  )
)

(define-private (verify-buffer-size-specification (buffer-parameter (buff 32)) (required-size uint))
  (is-eq (len buffer-parameter) required-size)
)

(define-private (assess-template-freshness (template-info { template-hash: (buff 32), biometric-classification: (string-ascii 20), template-establishment-block: uint, template-operational-flag: bool }))
  (let (
    (template-expiry-boundary (+ (get template-establishment-block template-info) (var-get template-expiration-timeframe)))
  )
    (> burn-block-height template-expiry-boundary)
  )
)

;; ADMINISTRATIVE CONTROL INTERFACE

(define-public (modify-gateway-operational-state (operational-flag bool))
  (begin
    (asserts! (confirm-administrator-privileges) ERR-ACCESS-DENIED)
    (var-set gateway-availability operational-flag)
    (ok true)
  )
)

(define-public (adjust-verification-confidence-requirements (revised-threshold uint))
  (begin
    (asserts! (confirm-administrator-privileges) ERR-ACCESS-DENIED)
    (asserts! (and (>= revised-threshold u50) (<= revised-threshold u100)) ERR-PARAMETER-VALUE-INVALID)
    (var-set verification-confidence-bar revised-threshold)
    (ok true)
  )
)

;; IDENTITY LIFECYCLE MANAGEMENT

(define-public (establish-new-identity-profile)
  (let ((requesting-principal tx-sender))
    (asserts! (var-get gateway-availability) ERR-ACCESS-DENIED)
    (asserts! (is-none (map-get? identity-profile-repository { identity-owner: requesting-principal })) ERR-TEMPLATE-DUPLICATE)
    (map-set identity-profile-repository
      { identity-owner: requesting-principal }
      {
        account-operational-state: true,
        profile-establishment-block: block-height,
        suspension-expiry-block: u0,
        template-count: u0
      }
    )
    (ok true)
  )
)

(define-public (suspend-identity-profile-operations (target-identity principal) (suspension-blocks uint))
  (begin
    (asserts! (or (confirm-administrator-privileges) (is-eq tx-sender target-identity)) ERR-PERMISSION-INSUFFICIENT)
    (asserts! (is-some (map-get? identity-profile-repository { identity-owner: target-identity })) ERR-IDENTITY-MISSING)
    (let ((target-identity-record (unwrap-panic (map-get? identity-profile-repository { identity-owner: target-identity }))))
      (map-set identity-profile-repository 
        { identity-owner: target-identity }
        (merge target-identity-record { 
          suspension-expiry-block: (+ burn-block-height suspension-blocks)
        })
      )
    )
    (ok true)
  )
)

;; BIOMETRIC TEMPLATE ADMINISTRATION (metadata only)

(define-public (register-biometric-template 
  (template-reference-code (string-ascii 64))
  (template-hash (buff 32))
  (biometric-classification (string-ascii 20))
)
  (let ((template-owner tx-sender))
    (asserts! (var-get gateway-availability) ERR-ACCESS-DENIED)
    (asserts! (validate-identity-operational-status template-owner) ERR-IDENTITY-MISSING)
    (asserts! (verify-text-parameter-constraints template-reference-code text-identifier-size-limit) ERR-PARAMETER-SIZE-EXCEEDED)
    (asserts! (verify-classification-parameter-constraints biometric-classification biometric-classification-size-limit) ERR-PARAMETER-SIZE-EXCEEDED)
    (asserts! (verify-buffer-size-specification template-hash cryptographic-hash-size) ERR-PARAMETER-SIZE-EXCEEDED)
    (asserts! (is-none (map-get? biometric-template-registry 
                        { identity-owner: template-owner, template-reference-code: template-reference-code })) 
              ERR-TEMPLATE-DUPLICATE)
    
    (let ((owner-identity-record (unwrap-panic (map-get? identity-profile-repository { identity-owner: template-owner }))))
      (map-set biometric-template-registry
        { identity-owner: template-owner, template-reference-code: template-reference-code }
        {
          template-hash: template-hash,
          biometric-classification: biometric-classification,
          template-establishment-block: burn-block-height,
          template-operational-flag: true
        }
      )
      (map-set identity-profile-repository 
        { identity-owner: template-owner }
        (merge owner-identity-record {
          template-count: (+ (get template-count owner-identity-record) u1)
        })
      )
    )
    (ok true)
  )
)

(define-public (deactivate-biometric-template 
  (template-owner-identity principal)
  (template-reference-code (string-ascii 64))
)
  (begin
    (asserts! (or (confirm-administrator-privileges) (is-eq tx-sender template-owner-identity)) ERR-PERMISSION-INSUFFICIENT)
    (asserts! (verify-text-parameter-constraints template-reference-code text-identifier-size-limit) ERR-PARAMETER-SIZE-EXCEEDED)
    (asserts! (is-some (map-get? biometric-template-registry 
                        { identity-owner: template-owner-identity, template-reference-code: template-reference-code })) 
              ERR-TEMPLATE-UNAVAILABLE)
    
    (let ((target-template-record (unwrap-panic (map-get? biometric-template-registry 
                                                  { identity-owner: template-owner-identity, template-reference-code: template-reference-code }))))
      (map-set biometric-template-registry 
        { identity-owner: template-owner-identity, template-reference-code: template-reference-code }
        (merge target-template-record { template-operational-flag: false })
      )
    )
    (ok true)
  )
)

;; DEVICE AUTHORIZATION MANAGEMENT

(define-public (enroll-authorized-device 
  (device-identification-code (string-ascii 64))
  (device-hash (buff 32))
)
  (let ((device-owner tx-sender))
    (asserts! (var-get gateway-availability) ERR-ACCESS-DENIED)
    (asserts! (validate-identity-operational-status device-owner) ERR-IDENTITY-MISSING)
    (asserts! (verify-text-parameter-constraints device-identification-code text-identifier-size-limit) ERR-PARAMETER-SIZE-EXCEEDED)
    (asserts! (verify-buffer-size-specification device-hash cryptographic-hash-size) ERR-PARAMETER-SIZE-EXCEEDED)
    (asserts! (is-none (map-get? device-authorization-registry 
                        { identity-owner: device-owner, device-identification-code: device-identification-code })) 
              ERR-TEMPLATE-DUPLICATE)
    
    (map-set device-authorization-registry
      { identity-owner: device-owner, device-identification-code: device-identification-code }
      {
        device-hash: device-hash,
        device-enrollment-block: burn-block-height,
        device-authorization-status: true
      }
    )
    (ok true)
  )
)

;; VERIFICATION RESULT LOGGING (called by off-chain verification service)

(define-public (log-verification-result
  (verification-subject-identity principal)
  (template-reference-code (string-ascii 64))
  (device-identification-code (string-ascii 64))
  (verification-successful bool)
  (verification-proof-hash (buff 32)) ;; Hash of off-chain verification proof
)
  (let ((log-id (var-get log-sequence)))
    (asserts! (var-get gateway-availability) ERR-ACCESS-DENIED)
    (asserts! (validate-identity-operational-status verification-subject-identity) ERR-IDENTITY-MISSING)
    (asserts! (not (evaluate-identity-suspension-status verification-subject-identity)) ERR-IDENTITY-SUSPENDED)
    (asserts! (verify-text-parameter-constraints template-reference-code text-identifier-size-limit) ERR-PARAMETER-SIZE-EXCEEDED)
    (asserts! (verify-text-parameter-constraints device-identification-code text-identifier-size-limit) ERR-PARAMETER-SIZE-EXCEEDED)
    (asserts! (verify-buffer-size-specification verification-proof-hash cryptographic-hash-size) ERR-PARAMETER-SIZE-EXCEEDED)
    
    ;; Verify template and device exist and are active
    (match (map-get? biometric-template-registry 
             { identity-owner: verification-subject-identity, template-reference-code: template-reference-code })
      template-record
      (begin
        (asserts! (get template-operational-flag template-record) ERR-TEMPLATE-UNAVAILABLE)
        (asserts! (not (assess-template-freshness template-record)) ERR-TEMPLATE-OUTDATED)
        
        (match (map-get? device-authorization-registry 
                 { identity-owner: verification-subject-identity, device-identification-code: device-identification-code })
          device-record
          (begin
            (asserts! (get device-authorization-status device-record) ERR-DEVICE-UNTRUSTED)
            
            ;; Log the verification result
            (map-set verification-results-log
              { log-entry-id: log-id }
              {
                subject-identity: verification-subject-identity,
                verification-block: burn-block-height,
                verification-successful: verification-successful,
                template-reference: template-reference-code,
                device-reference: device-identification-code
              }
            )
            (var-set log-sequence (+ log-id u1))
            (ok log-id)
          )
          ERR-DEVICE-UNTRUSTED
        )
      )
      ERR-TEMPLATE-UNAVAILABLE
    )
  )
)

;; DATA RETRIEVAL INTERFACE

(define-read-only (retrieve-identity-profile-information (identity-owner principal))
  (map-get? identity-profile-repository { identity-owner: identity-owner })
)

(define-read-only (retrieve-template-metadata (identity-owner principal) (template-reference-code (string-ascii 64)))
  (map-get? biometric-template-registry { identity-owner: identity-owner, template-reference-code: template-reference-code })
)

(define-read-only (retrieve-device-authorization-details (identity-owner principal) (device-identification-code (string-ascii 64)))
  (map-get? device-authorization-registry { identity-owner: identity-owner, device-identification-code: device-identification-code })
)

(define-read-only (retrieve-verification-log-entry (log-entry-id uint))
  (map-get? verification-results-log { log-entry-id: log-entry-id })
)

(define-read-only (retrieve-system-configuration)
  {
    gateway-availability: (var-get gateway-availability),
    verification-confidence-bar: (var-get verification-confidence-bar),
    failure-tolerance-limit: (var-get failure-tolerance-limit),
    template-expiration-timeframe: (var-get template-expiration-timeframe)
  }
)

(define-read-only (evaluate-identity-suspension-state (identity-owner principal))
  (evaluate-identity-suspension-status identity-owner)
)