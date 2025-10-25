;; Strata - Quadratic Funding Platform
;; A decentralized quadratic funding protocol on Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-round-not-active (err u104))
(define-constant err-round-ended (err u105))
(define-constant err-already-contributed (err u106))
(define-constant err-unauthorized (err u107))

;; Data Variables
(define-data-var round-counter uint u0)
(define-data-var platform-fee-percentage uint u200) ;; 2% (in basis points)

;; Data Maps
(define-map funding-rounds
  uint
  {
    name: (string-ascii 50),
    description: (string-ascii 500),
    creator: principal,
    matching-pool: uint,
    total-contributions: uint,
    start-block: uint,
    end-block: uint,
    is-active: bool,
    is-finalized: bool
  }
)

(define-map projects
  { round-id: uint, project-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    description: (string-ascii 500),
    total-raised: uint,
    contributor-count: uint,
    is-active: bool
  }
)

(define-map project-counter
  uint
  uint
)

(define-map contributions
  { round-id: uint, project-id: uint, contributor: principal }
  {
    amount: uint,
    block-height: uint
  }
)

(define-map project-contributors
  { round-id: uint, project-id: uint }
  (list 1000 principal)
)

;; Read-only functions
(define-read-only (get-funding-round (round-id uint))
  (map-get? funding-rounds round-id)
)

(define-read-only (get-project (round-id uint) (project-id uint))
  (map-get? projects { round-id: round-id, project-id: project-id })
)

(define-read-only (get-contribution (round-id uint) (project-id uint) (contributor principal))
  (map-get? contributions { round-id: round-id, project-id: project-id, contributor: contributor })
)

(define-read-only (get-round-counter)
  (var-get round-counter)
)

(define-read-only (get-project-count (round-id uint))
  (default-to u0 (map-get? project-counter round-id))
)

;; Helper function for square root using Newton's method (iterative approximation)
;; This calculates sqrt using a lookup table approach for common values
(define-read-only (sqrt (n uint))
  (if (<= n u1)
    n
    (if (<= n u4)
      u2
      (if (<= n u9)
        u3
        (if (<= n u16)
          u4
          (if (<= n u25)
            u5
            (if (<= n u36)
              u6
              (if (<= n u49)
                u7
                (if (<= n u64)
                  u8
                  (if (<= n u81)
                    u9
                    (if (<= n u100)
                      u10
                      (if (<= n u144)
                        u12
                        (if (<= n u196)
                          u14
                          (if (<= n u256)
                            u16
                            (if (<= n u400)
                              u20
                              (if (<= n u625)
                                u25
                                (if (<= n u900)
                                  u30
                                  (if (<= n u1600)
                                    u40
                                    (if (<= n u2500)
                                      u50
                                      (if (<= n u10000)
                                        u100
                                        (if (<= n u40000)
                                          u200
                                          (if (<= n u90000)
                                            u300
                                            (if (<= n u160000)
                                              u400
                                              (if (<= n u1000000)
                                                u1000
                                                u1000
                                              )
                                            )
                                          )
                                        )
                                      )
                                    )
                                  )
                                )
                              )
                            )
                          )
                        )
                      )
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Calculate matching amount for a project
(define-read-only (calculate-matching-amount (round-id uint) (project-id uint))
  (let
    (
      (round (unwrap! (get-funding-round round-id) u0))
      (project (unwrap! (get-project round-id project-id) u0))
      (matching-pool (get matching-pool round))
      (contributor-count (get contributor-count project))
    )
    ;; Simplified quadratic funding: sqrt(contributor-count) * base-amount
    ;; In production, you'd calculate sum of sqrt of individual contributions
    (if (> contributor-count u0)
      (* (sqrt contributor-count) u1000000) ;; 1 STX per sqrt of contributors
      u0
    )
  )
)

;; Public functions

;; Create a new funding round
(define-public (create-round 
  (name (string-ascii 50))
  (description (string-ascii 500))
  (duration-blocks uint))
  (let
    (
      (new-round-id (+ (var-get round-counter) u1))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height duration-blocks))
    )
    (map-set funding-rounds new-round-id {
      name: name,
      description: description,
      creator: tx-sender,
      matching-pool: u0,
      total-contributions: u0,
      start-block: start-block,
      end-block: end-block,
      is-active: true,
      is-finalized: false
    })
    (var-set round-counter new-round-id)
    (map-set project-counter new-round-id u0)
    (ok new-round-id)
  )
)

;; Add funds to matching pool
(define-public (add-to-matching-pool (round-id uint) (amount uint))
  (let
    (
      (round (unwrap! (get-funding-round round-id) err-not-found))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set funding-rounds round-id
      (merge round { matching-pool: (+ (get matching-pool round) amount) })
    )
    (ok true)
  )
)

;; Submit a project to a funding round
(define-public (submit-project
  (round-id uint)
  (name (string-ascii 50))
  (description (string-ascii 500)))
  (let
    (
      (round (unwrap! (get-funding-round round-id) err-not-found))
      (current-project-count (get-project-count round-id))
      (new-project-id (+ current-project-count u1))
    )
    (asserts! (get is-active round) err-round-not-active)
    (asserts! (< stacks-block-height (get end-block round)) err-round-ended)
    
    (map-set projects 
      { round-id: round-id, project-id: new-project-id }
      {
        owner: tx-sender,
        name: name,
        description: description,
        total-raised: u0,
        contributor-count: u0,
        is-active: true
      }
    )
    (map-set project-counter round-id new-project-id)
    (ok new-project-id)
  )
)

;; Contribute to a project
(define-public (contribute (round-id uint) (project-id uint) (amount uint))
  (let
    (
      (round (unwrap! (get-funding-round round-id) err-not-found))
      (project (unwrap! (get-project round-id project-id) err-not-found))
      (existing-contribution (get-contribution round-id project-id tx-sender))
    )
    (asserts! (get is-active round) err-round-not-active)
    (asserts! (>= stacks-block-height (get start-block round)) err-round-not-active)
    (asserts! (< stacks-block-height (get end-block round)) err-round-ended)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-none existing-contribution) err-already-contributed)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record contribution
    (map-set contributions
      { round-id: round-id, project-id: project-id, contributor: tx-sender }
      { amount: amount, block-height: stacks-block-height }
    )
    
    ;; Update project stats
    (map-set projects
      { round-id: round-id, project-id: project-id }
      (merge project {
        total-raised: (+ (get total-raised project) amount),
        contributor-count: (+ (get contributor-count project) u1)
      })
    )
    
    ;; Update round stats
    (map-set funding-rounds round-id
      (merge round {
        total-contributions: (+ (get total-contributions round) amount)
      })
    )
    
    (ok true)
  )
)

;; Finalize round and distribute matching funds
(define-public (finalize-round (round-id uint))
  (let
    (
      (round (unwrap! (get-funding-round round-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator round)) err-unauthorized)
    (asserts! (>= stacks-block-height (get end-block round)) err-round-not-active)
    (asserts! (not (get is-finalized round)) err-already-exists)
    
    (map-set funding-rounds round-id
      (merge round { is-finalized: true, is-active: false })
    )
    (ok true)
  )
)

;; Withdraw funds (for project owners after round ends)
(define-public (withdraw-funds (round-id uint) (project-id uint))
  (let
    (
      (round (unwrap! (get-funding-round round-id) err-not-found))
      (project (unwrap! (get-project round-id project-id) err-not-found))
      (matching-amount (calculate-matching-amount round-id project-id))
      (total-amount (+ (get total-raised project) matching-amount))
    )
    (asserts! (is-eq tx-sender (get owner project)) err-unauthorized)
    (asserts! (get is-finalized round) err-round-not-active)
    
    ;; Transfer funds from contract to project owner
    (try! (as-contract (stx-transfer? total-amount tx-sender (get owner project))))
    
    ;; Mark project as inactive
    (map-set projects
      { round-id: round-id, project-id: project-id }
      (merge project { is-active: false })
    )
    
    (ok total-amount)
  )
)

;; Admin function to update platform fee
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)