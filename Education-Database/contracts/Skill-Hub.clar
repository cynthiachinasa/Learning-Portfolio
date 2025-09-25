;; Decentralized Learning Portfolio Smart Contract
;; This contract manages portable, blockchain-based learning records
;; allowing learners to maintain ownership of their educational achievements

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-RECORD-NOT-FOUND (err u101))
(define-constant ERR-INVALID-ISSUER (err u102))
(define-constant ERR-RECORD-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-PARAMETERS (err u104))
(define-constant ERR-INSUFFICIENT-PERMISSIONS (err u105))
(define-constant ERR-VERIFICATION-FAILED (err u106))
(define-constant ERR-PORTFOLIO-NOT-FOUND (err u107))
(define-constant ERR-ENDORSEMENT-EXISTS (err u108))
(define-constant ERR-SKILL-NOT-FOUND (err u109))
(define-constant ERR-INVALID-PRINCIPAL (err u110))

;; Validation constants for data integrity
(define-constant MIN-TITLE-LENGTH u3)
(define-constant MAX-TITLE-LENGTH u100)
(define-constant MIN-DESCRIPTION-LENGTH u10)
(define-constant MAX-DESCRIPTION-LENGTH u500)
(define-constant MAX-SKILLS-PER-RECORD u20)
(define-constant MAX-SKILL-LEVEL u10)

;; Contract owner for administrative functions
(define-constant CONTRACT-OWNER tx-sender)

;; Data structures for learning records
(define-map learning-records
    {record-id: uint}
    {
        learner: principal,
        issuer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        completion-date: uint,
        verification-hash: (buff 32),
        skills: (list 20 (string-ascii 50)),
        credential-type: (string-ascii 50),
        is-verified: bool,
        created-at: uint
    }
)

;; Portfolio structure for organizing records by learner
(define-map learner-portfolios
    {learner: principal}
    {
        total-records: uint,
        records: (list 100 uint),
        public-visibility: bool,
        created-at: uint,
        last-updated: uint
    }
)

;; Authorized issuers who can create verified records
(define-map authorized-issuers
    {issuer: principal}
    {
        name: (string-ascii 100),
        is-active: bool,
        authorized-at: uint,
        total-issued: uint
    }
)

;; Skills registry for standardization
(define-map skills-registry
    {skill-name: (string-ascii 50)}
    {
        category: (string-ascii 30),
        description: (string-ascii 200),
        created-at: uint
    }
)

;; Endorsements for peer validation
(define-map skill-endorsements
    {learner: principal, skill: (string-ascii 50), endorser: principal}
    {
        level: uint,
        comments: (string-ascii 200),
        endorsed-at: uint
    }
)

;; Global counters
(define-data-var next-record-id uint u1)
(define-data-var total-portfolios uint u0)
(define-data-var total-skills uint u0)

;; Helper function to validate string length
(define-private (is-valid-string-length (str (string-ascii 500)) (min-len uint) (max-len uint))
    (let ((str-len (len str)))
        (and (>= str-len min-len) (<= str-len max-len))
    )
)

;; Helper function to validate skill level
(define-private (is-valid-skill-level (level uint))
    (and (>= level u1) (<= level MAX-SKILL-LEVEL))
)

;; Helper function to validate principal (non-zero address check)
(define-private (is-valid-principal (principal-to-check principal))
    (not (is-eq principal-to-check 'SP000000000000000000002Q6VF78))
)

;; Helper function to validate verification hash
(define-private (is-valid-verification-hash (hash (buff 32)))
    (> (len hash) u0)
)

;; Helper function to validate credential type
(define-private (is-valid-credential-type (cred-type (string-ascii 50)))
    (and (> (len cred-type) u0) (<= (len cred-type) u50))
)

;; Helper function to validate comments
(define-private (is-valid-comments (comments (string-ascii 200)))
    (and (<= (len comments) u200) (>= (len comments) u0))
)

;; Function to register as an authorized issuer
(define-public (register-as-issuer (name (string-ascii 100)))
    (begin
        (asserts! (is-valid-string-length name u3 u100) ERR-INVALID-PARAMETERS)
        (asserts! (is-none (map-get? authorized-issuers {issuer: tx-sender})) ERR-RECORD-ALREADY-EXISTS)
        (map-set authorized-issuers 
            {issuer: tx-sender}
            {
                name: name,
                is-active: true,
                authorized-at: block-height,
                total-issued: u0
            }
        )
        (ok true)
    )
)

;; Function to create a learning portfolio
(define-public (create-portfolio (public-visibility bool))
    (let ((existing-portfolio (map-get? learner-portfolios {learner: tx-sender})))
        (asserts! (is-none existing-portfolio) ERR-RECORD-ALREADY-EXISTS)
        (map-set learner-portfolios
            {learner: tx-sender}
            {
                total-records: u0,
                records: (list),
                public-visibility: public-visibility,
                created-at: block-height,
                last-updated: block-height
            }
        )
        (var-set total-portfolios (+ (var-get total-portfolios) u1))
        (ok true)
    )
)

;; Function to add a learning record
(define-public (add-learning-record 
    (learner principal)
    (title (string-ascii 100))
    (description (string-ascii 500))
    (completion-date uint)
    (verification-hash (buff 32))
    (skills (list 20 (string-ascii 50)))
    (credential-type (string-ascii 50))
)
    (let (
        (record-id (var-get next-record-id))
        (issuer-info (map-get? authorized-issuers {issuer: tx-sender}))
    )
        ;; Validate issuer authorization
        (asserts! (is-some issuer-info) ERR-INVALID-ISSUER)
        (asserts! (get is-active (unwrap! issuer-info ERR-INVALID-ISSUER)) ERR-INVALID-ISSUER)
        
        ;; Validate parameters first
        (asserts! (is-valid-principal learner) ERR-INVALID-PRINCIPAL)
        (asserts! (is-valid-string-length title MIN-TITLE-LENGTH MAX-TITLE-LENGTH) ERR-INVALID-PARAMETERS)
        (asserts! (is-valid-string-length description MIN-DESCRIPTION-LENGTH MAX-DESCRIPTION-LENGTH) ERR-INVALID-PARAMETERS)
        (asserts! (<= (len skills) MAX-SKILLS-PER-RECORD) ERR-INVALID-PARAMETERS)
        (asserts! (<= completion-date block-height) ERR-INVALID-PARAMETERS)
        (asserts! (is-valid-verification-hash verification-hash) ERR-INVALID-PARAMETERS)
        (asserts! (is-valid-credential-type credential-type) ERR-INVALID-PARAMETERS)
        
        ;; Get portfolio after validation
        (let ((portfolio (map-get? learner-portfolios {learner: learner})))
            ;; Ensure learner has a portfolio
            (asserts! (is-some portfolio) ERR-PORTFOLIO-NOT-FOUND)
            
            ;; Create the learning record
            (map-set learning-records
                {record-id: record-id}
                {
                    learner: learner,
                    issuer: tx-sender,
                    title: title,
                    description: description,
                    completion-date: completion-date,
                    verification-hash: verification-hash,
                    skills: skills,
                    credential-type: credential-type,
                    is-verified: true,
                    created-at: block-height
                }
            )
            
            ;; Update portfolio
            (let ((current-portfolio (unwrap! portfolio ERR-PORTFOLIO-NOT-FOUND)))
                (map-set learner-portfolios
                    {learner: learner}
                    (merge current-portfolio {
                        total-records: (+ (get total-records current-portfolio) u1),
                        records: (unwrap! (as-max-len? (append (get records current-portfolio) record-id) u100) ERR-INVALID-PARAMETERS),
                        last-updated: block-height
                    })
                )
            )
        )
        
        ;; Update issuer stats
        (let ((current-issuer (unwrap! issuer-info ERR-INVALID-ISSUER)))
            (map-set authorized-issuers
                {issuer: tx-sender}
                (merge current-issuer {
                    total-issued: (+ (get total-issued current-issuer) u1)
                })
            )
        )
        
        ;; Increment record counter
        (var-set next-record-id (+ record-id u1))
        (ok record-id)
    )
)

;; Function to register a new skill in the registry
(define-public (register-skill 
    (skill-name (string-ascii 50))
    (category (string-ascii 30))
    (description (string-ascii 200))
)
    (begin
        (asserts! (is-valid-string-length skill-name u2 u50) ERR-INVALID-PARAMETERS)
        (asserts! (is-valid-string-length category u2 u30) ERR-INVALID-PARAMETERS)
        (asserts! (is-valid-string-length description u5 u200) ERR-INVALID-PARAMETERS)
        (asserts! (is-none (map-get? skills-registry {skill-name: skill-name})) ERR-RECORD-ALREADY-EXISTS)
        
        (map-set skills-registry
            {skill-name: skill-name}
            {
                category: category,
                description: description,
                created-at: block-height
            }
        )
        (var-set total-skills (+ (var-get total-skills) u1))
        (ok true)
    )
)

;; Function to endorse a skill for a learner
(define-public (endorse-skill 
    (learner principal)
    (skill (string-ascii 50))
    (level uint)
    (comments (string-ascii 200))
)
    (begin
        ;; Validate parameters first
        (asserts! (is-valid-principal learner) ERR-INVALID-PRINCIPAL)
        (asserts! (is-valid-skill-level level) ERR-INVALID-PARAMETERS)
        (asserts! (is-some (map-get? skills-registry {skill-name: skill})) ERR-SKILL-NOT-FOUND)
        (asserts! (not (is-eq learner tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-comments comments) ERR-INVALID-PARAMETERS)
        
        (let ((endorsement-key {learner: learner, skill: skill, endorser: tx-sender}))
            (asserts! (is-none (map-get? skill-endorsements endorsement-key)) ERR-ENDORSEMENT-EXISTS)
            
            (map-set skill-endorsements
                endorsement-key
                {
                    level: level,
                    comments: comments,
                    endorsed-at: block-height
                }
            )
        )
        (ok true)
    )
)

;; Function to verify a learning record
(define-public (verify-record (record-id uint) (verification-data (buff 32)))
    (let ((record (map-get? learning-records {record-id: record-id})))
        (asserts! (is-some record) ERR-RECORD-NOT-FOUND)
        (let ((record-data (unwrap! record ERR-RECORD-NOT-FOUND)))
            (asserts! (is-eq (get verification-hash record-data) verification-data) ERR-VERIFICATION-FAILED)
            (ok {
                is-valid: true,
                issuer: (get issuer record-data),
                learner: (get learner record-data),
                title: (get title record-data),
                completion-date: (get completion-date record-data)
            })
        )
    )
)

;; Function to update portfolio visibility
(define-public (update-portfolio-visibility (public-visibility bool))
    (let ((portfolio (map-get? learner-portfolios {learner: tx-sender})))
        (asserts! (is-some portfolio) ERR-PORTFOLIO-NOT-FOUND)
        (let ((current-portfolio (unwrap! portfolio ERR-PORTFOLIO-NOT-FOUND)))
            (map-set learner-portfolios
                {learner: tx-sender}
                (merge current-portfolio {
                    public-visibility: public-visibility,
                    last-updated: block-height
                })
            )
        )
        (ok true)
    )
)

;; Read-only function to get learning record details
(define-read-only (get-learning-record (record-id uint))
    (map-get? learning-records {record-id: record-id})
)

;; Read-only function to get learner portfolio
(define-read-only (get-learner-portfolio (learner principal))
    (map-get? learner-portfolios {learner: learner})
)

;; Read-only function to get issuer information
(define-read-only (get-issuer-info (issuer principal))
    (map-get? authorized-issuers {issuer: issuer})
)

;; Read-only function to get skill information
(define-read-only (get-skill-info (skill-name (string-ascii 50)))
    (map-get? skills-registry {skill-name: skill-name})
)

;; Read-only function to get skill endorsement
(define-read-only (get-skill-endorsement (learner principal) (skill (string-ascii 50)) (endorser principal))
    (map-get? skill-endorsements {learner: learner, skill: skill, endorser: endorser})
)

;; Read-only function to check if portfolio is public
(define-read-only (is-portfolio-public (learner principal))
    (match (map-get? learner-portfolios {learner: learner})
        portfolio (get public-visibility portfolio)
        false
    )
)

;; Read-only function to get contract statistics
(define-read-only (get-contract-stats)
    {
        total-records: (- (var-get next-record-id) u1),
        total-portfolios: (var-get total-portfolios),
        total-skills: (var-get total-skills)
    }
)

;; Administrative function to deactivate an issuer
(define-public (deactivate-issuer (issuer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-principal issuer) ERR-INVALID-PRINCIPAL)
        
        (let ((issuer-info (map-get? authorized-issuers {issuer: issuer})))
            (asserts! (is-some issuer-info) ERR-INVALID-ISSUER)
            (let ((current-issuer (unwrap! issuer-info ERR-INVALID-ISSUER)))
                (map-set authorized-issuers
                    {issuer: issuer}
                    (merge current-issuer {is-active: false})
                )
            )
        )
        (ok true)
    )
)