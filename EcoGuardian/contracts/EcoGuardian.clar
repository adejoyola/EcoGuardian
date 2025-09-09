;; EcoGuardian - Decentralized Environmental Conservation Protocol
;; A smart contract for managing environmental projects through carbon credits and community voting

;; Constants
(define-constant project-admin tx-sender)
(define-constant err-admin-only (err u200))
(define-constant err-guardian-not-found (err u201))
(define-constant err-insufficient-credits (err u202))
(define-constant err-guardian-exists (err u203))
(define-constant err-invalid-credits (err u204))
(define-constant err-initiative-expired (err u205))
(define-constant err-vote-recorded (err u206))
(define-constant err-not-guardian (err u207))

;; Data Variables
(define-data-var total-carbon-credits uint u0)
(define-data-var initiative-counter uint u0)
(define-data-var conservation-threshold uint u80) ;; 80% conservation approval threshold

;; Data Maps
(define-map eco-guardians 
    principal 
    {
        carbon-credits: uint,
        eco-rating: uint,
        last-activity-block: uint,
        is-certified: bool
    }
)

(define-map conservation-initiatives 
    uint 
    {
        coordinator: principal,
        project-name: (string-ascii 100),
        impact-description: (string-utf8 500),
        support-votes: uint,
        opposition-votes: uint,
        deadline-block: uint,
        implemented: bool,
        initiative-category: (string-ascii 20)
    }
)

(define-map guardian-votes 
    {initiative-id: uint, guardian: principal}
    {decision: bool, influence-power: uint}
)

(define-map eco-ratings
    principal
    {
        rating: uint,
        last-assessment: uint,
        green-actions: uint
    }
)

;; Read-only functions
(define-read-only (get-guardian-profile (guardian principal))
    (map-get? eco-guardians guardian)
)

(define-read-only (get-conservation-initiative (initiative-id uint))
    (map-get? conservation-initiatives initiative-id)
)

(define-read-only (get-guardian-vote (initiative-id uint) (guardian principal))
    (map-get? guardian-votes {initiative-id: initiative-id, guardian: guardian})
)

(define-read-only (get-eco-rating (user principal))
    (map-get? eco-ratings user)
)

(define-read-only (get-total-carbon-credits)
    (var-get total-carbon-credits)
)

(define-read-only (get-initiative-count)
    (var-get initiative-counter)
)

(define-read-only (calculate-influence-power (guardian principal))
    (let ((guardian-data (unwrap! (map-get? eco-guardians guardian) u0))
          (rating-data (default-to {rating: u50, last-assessment: u0, green-actions: u0} 
                                    (map-get? eco-ratings guardian))))
        (* (get carbon-credits guardian-data) (get rating rating-data))
    )
)

(define-read-only (is-initiative-active (initiative-id uint))
    (match (map-get? conservation-initiatives initiative-id)
        initiative (< stacks-block-height (get deadline-block initiative))
        false
    )
)

;; Public functions
(define-public (deposit-carbon-credits (credits uint))
    (let ((current-balance (stx-get-balance tx-sender))
          (existing-guardian (default-to {carbon-credits: u0, eco-rating: u50, last-activity-block: stacks-block-height, is-certified: false}
                                    (map-get? eco-guardians tx-sender))))
        (asserts! (>= current-balance credits) err-insufficient-credits)
        (asserts! (> credits u0) err-invalid-credits)
        
        (try! (stx-transfer? credits tx-sender (as-contract tx-sender)))
        
        (map-set eco-guardians tx-sender 
            {
                carbon-credits: (+ (get carbon-credits existing-guardian) credits),
                eco-rating: (get eco-rating existing-guardian),
                last-activity-block: stacks-block-height,
                is-certified: true
            }
        )
        
        (var-set total-carbon-credits (+ (var-get total-carbon-credits) credits))
        
        ;; Initialize eco rating if new guardian
        (if (is-eq (get carbon-credits existing-guardian) u0)
            (map-set eco-ratings tx-sender 
                {rating: u50, last-assessment: stacks-block-height, green-actions: u0})
            true
        )
        
        (ok credits)
    )
)

(define-public (withdraw-carbon-credits (credits uint))
    (let ((guardian-data (unwrap! (map-get? eco-guardians tx-sender) err-guardian-not-found)))
        (asserts! (>= (get carbon-credits guardian-data) credits) err-insufficient-credits)
        (asserts! (> credits u0) err-invalid-credits)
        
        (try! (as-contract (stx-transfer? credits tx-sender tx-sender)))
        
        (let ((remaining-credits (- (get carbon-credits guardian-data) credits)))
            (if (is-eq remaining-credits u0)
                (map-delete eco-guardians tx-sender)
                (map-set eco-guardians tx-sender 
                    (merge guardian-data {carbon-credits: remaining-credits})
                )
            )
        )
        
        (var-set total-carbon-credits (- (var-get total-carbon-credits) credits))
        (ok credits)
    )
)

(define-public (launch-conservation-initiative (project-name (string-ascii 100)) 
                               (impact-description (string-utf8 500))
                               (initiative-category (string-ascii 20))
                               (duration uint))
    (let ((initiative-id (+ (var-get initiative-counter) u1))
          (guardian-data (unwrap! (map-get? eco-guardians tx-sender) err-not-guardian)))
        
        (asserts! (get is-certified guardian-data) err-not-guardian)
        (asserts! (> (get carbon-credits guardian-data) u500) err-insufficient-credits) ;; Minimum credits to propose
        
        (map-set conservation-initiatives initiative-id 
            {
                coordinator: tx-sender,
                project-name: project-name,
                impact-description: impact-description,
                support-votes: u0,
                opposition-votes: u0,
                deadline-block: (+ stacks-block-height duration),
                implemented: false,
                initiative-category: initiative-category
            }
        )
        
        (var-set initiative-counter initiative-id)
        (ok initiative-id)
    )
)

(define-public (cast-conservation-vote (initiative-id uint) (support bool))
    (let ((initiative-data (unwrap! (map-get? conservation-initiatives initiative-id) err-guardian-not-found))
          (guardian-data (unwrap! (map-get? eco-guardians tx-sender) err-not-guardian))
          (influence-power (calculate-influence-power tx-sender))
          (vote-key {initiative-id: initiative-id, guardian: tx-sender}))
        
        (asserts! (get is-certified guardian-data) err-not-guardian)
        (asserts! (< stacks-block-height (get deadline-block initiative-data)) err-initiative-expired)
        (asserts! (is-none (map-get? guardian-votes vote-key)) err-vote-recorded)
        
        (map-set guardian-votes vote-key {decision: support, influence-power: influence-power})
        
        (if support
            (map-set conservation-initiatives initiative-id 
                (merge initiative-data {support-votes: (+ (get support-votes initiative-data) influence-power)}))
            (map-set conservation-initiatives initiative-id 
                (merge initiative-data {opposition-votes: (+ (get opposition-votes initiative-data) influence-power)}))
        )
        
        ;; Update eco rating for participation
        (enhance-eco-rating tx-sender u3)
        (ok true)
    )
)

(define-public (implement-initiative (initiative-id uint))
    (let ((initiative-data (unwrap! (map-get? conservation-initiatives initiative-id) err-guardian-not-found)))
        (asserts! (>= stacks-block-height (get deadline-block initiative-data)) err-initiative-expired)
        (asserts! (not (get implemented initiative-data)) err-guardian-exists)
        
        (let ((total-votes (+ (get support-votes initiative-data) (get opposition-votes initiative-data)))
              (approval-percentage (if (> total-votes u0) 
                               (/ (* (get support-votes initiative-data) u100) total-votes) 
                               u0)))
            
            (map-set conservation-initiatives initiative-id 
                (merge initiative-data {implemented: true}))
            
            ;; If initiative passed, update eco ratings
            (if (>= approval-percentage (var-get conservation-threshold))
                (begin
                    (enhance-eco-rating (get coordinator initiative-data) u8)
                    (ok {approved: true, approval-percentage: approval-percentage})
                )
                (ok {approved: false, approval-percentage: approval-percentage})
            )
        )
    )
)

(define-public (harvest-green-rewards)
    (let ((guardian-data (unwrap! (map-get? eco-guardians tx-sender) err-not-guardian))
          (blocks-since-activity (- stacks-block-height (get last-activity-block guardian-data)))
          (rating-data (default-to {rating: u50, last-assessment: u0, green-actions: u0} 
                                    (map-get? eco-ratings tx-sender)))
          (green-reward (/ (* (get carbon-credits guardian-data) (get rating rating-data) blocks-since-activity) u15000)))
        
        (asserts! (get is-certified guardian-data) err-not-guardian)
        (asserts! (> green-reward u0) err-invalid-credits)
        
        (map-set eco-guardians tx-sender 
            (merge guardian-data {last-activity-block: stacks-block-height}))
        
        (ok green-reward)
    )
)

(define-public (adjust-conservation-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender project-admin) err-admin-only)
        (asserts! (and (>= new-threshold u1) (<= new-threshold u100)) err-invalid-credits)
        (var-set conservation-threshold new-threshold)
        (ok new-threshold)
    )
)

;; Private functions
(define-private (enhance-eco-rating (user principal) (points uint))
    (let ((current-data (default-to {rating: u50, last-assessment: u0, green-actions: u0} 
                          (map-get? eco-ratings user)))
          (enhanced-rating (+ (get rating current-data) points))
          (final-rating (if (<= enhanced-rating u100) enhanced-rating u100)))
        (map-set eco-ratings user 
            {
                rating: final-rating,
                last-assessment: stacks-block-height,
                green-actions: (+ (get green-actions current-data) u1)
            }
        )
    )
)

;; Contract initialization
(begin
    (map-set eco-ratings project-admin 
        {rating: u100, last-assessment: stacks-block-height, green-actions: u0})
)