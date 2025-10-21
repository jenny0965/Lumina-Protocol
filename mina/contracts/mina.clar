;; Lumina Protocol - Decentralized Lending with Dynamic Collateralization
;; A robust over-collateralized lending protocol with automated liquidation mechanics

;; Define constants
(define-constant protocol-administrator tx-sender)
(define-constant err-unauthorized-access (err u100))
(define-constant err-inadequate-funds (err u101))
(define-constant err-invalid-debtor (err u102))
(define-constant err-arithmetic-overflow (err u103))
(define-constant err-collateral-threshold-breach (err u104))
(define-constant err-liquidation-criteria-unmet (err u105))
(define-constant annual-yield-rate u50) ;; 5% annual yield (50 basis points)
(define-constant blocks-annual-cycle u52560) ;; 1 block per 10 minutes average
(define-constant pledge-ratio-minimum u150) ;; 150% minimum pledge requirement
(define-constant liquidation-trigger-ratio u130) ;; 130% liquidation activation threshold
(define-constant liquidator-bounty-rate u10) ;; 10% liquidator incentive

;; Define fungible token
(define-fungible-token lumina-rewards)

;; Define data variables
(define-data-var treasury-reserves uint u0)
(define-data-var last-yield-calculation uint u0)

;; Define data maps
(define-map depositor-balances principal uint)
(define-map outstanding-loans principal uint)
(define-map loan-origination-blocks principal uint)
(define-map pledged-assets principal uint)

;; Helper functions
(define-read-only (safe-addition (operand-a uint) (operand-b uint))
  (ok (+ operand-a operand-b)))

(define-read-only (safe-multiplication (operand-a uint) (operand-b uint))
  (ok (* operand-a operand-b)))

(define-read-only (compute-accrued-yield (principal-amount uint) (elapsed-blocks uint))
  (let
    (
      (yield-per-block (/ annual-yield-rate blocks-annual-cycle))
      (yield-accumulation (unwrap! (safe-multiplication principal-amount (unwrap! (safe-multiplication elapsed-blocks yield-per-block) err-arithmetic-overflow)) err-arithmetic-overflow))
    )
    (ok (/ yield-accumulation u10000))))

(define-read-only (compute-borrowing-capacity (pledge-amount uint))
  (ok (/ (* pledge-amount u100) pledge-ratio-minimum)))

;; Public functions
(define-public (pledge-collateral (transfer-amount uint))
  (let
    (
      (existing-pledge (default-to u0 (map-get? pledged-assets tx-sender)))
      (updated-pledge (unwrap! (safe-addition existing-pledge transfer-amount) err-arithmetic-overflow))
    )
    (try! (stx-transfer? transfer-amount tx-sender (as-contract tx-sender)))
    (map-set pledged-assets tx-sender updated-pledge)
    (ok true)))

(define-public (reclaim-collateral (withdrawal-amount uint))
  (let
    (
      (existing-pledge (default-to u0 (map-get? pledged-assets tx-sender)))
      (current-obligation (unwrap! (fetch-total-obligation tx-sender) err-arithmetic-overflow))
      (remaining-pledge (- existing-pledge withdrawal-amount))
    )
    (asserts! (>= existing-pledge withdrawal-amount) err-inadequate-funds)
    (asserts! (>= (unwrap! (compute-borrowing-capacity remaining-pledge) err-arithmetic-overflow) current-obligation) err-collateral-threshold-breach)
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
    (map-set pledged-assets tx-sender remaining-pledge)
    (ok true)))

(define-public (initiate-loan (loan-amount uint))
  (let 
    (
      (current-obligation (unwrap! (fetch-total-obligation tx-sender) err-arithmetic-overflow))
      (existing-pledge (default-to u0 (map-get? pledged-assets tx-sender)))
      (updated-obligation (+ current-obligation loan-amount))
      (current-block-height block-height)
    )
    (asserts! (<= loan-amount (var-get treasury-reserves)) err-inadequate-funds)
    (asserts! (<= updated-obligation (unwrap! (compute-borrowing-capacity existing-pledge) err-arithmetic-overflow)) err-collateral-threshold-breach)
    (try! (as-contract (stx-transfer? loan-amount tx-sender tx-sender)))
    (map-set outstanding-loans tx-sender updated-obligation)
    (map-set loan-origination-blocks tx-sender current-block-height)
    (var-set treasury-reserves (- (var-get treasury-reserves) loan-amount))
    (ok true)))

(define-public (settle-obligation (payment-amount uint))
  (let 
    (
      (current-obligation (unwrap! (fetch-total-obligation tx-sender) err-arithmetic-overflow))
      (current-block-height block-height)
    )
    (asserts! (>= current-obligation payment-amount) err-invalid-debtor)
    (try! (stx-transfer? payment-amount tx-sender (as-contract tx-sender)))
    (if (< payment-amount current-obligation)
      (begin
        (map-set outstanding-loans tx-sender (- current-obligation payment-amount))
        (map-set loan-origination-blocks tx-sender current-block-height))
      (begin
        (map-delete outstanding-loans tx-sender)
        (map-delete loan-origination-blocks tx-sender)))
    (var-set treasury-reserves (+ (var-get treasury-reserves) payment-amount))
    (ok true)))

(define-public (execute-liquidation (debtor-address principal))
  (let
    (
      (debtor-obligation (unwrap! (fetch-total-obligation debtor-address) err-arithmetic-overflow))
      (debtor-pledge (default-to u0 (map-get? pledged-assets debtor-address)))
      (pledge-valuation (unwrap! (safe-multiplication debtor-pledge u100) err-arithmetic-overflow))
      (obligation-threshold (unwrap! (safe-multiplication debtor-obligation liquidation-trigger-ratio) err-arithmetic-overflow))
    )
    (asserts! (> obligation-threshold pledge-valuation) err-liquidation-criteria-unmet)
    (let
      (
        (settlement-requirement (unwrap! (safe-multiplication debtor-obligation pledge-ratio-minimum) err-arithmetic-overflow))
        (normalized-settlement (/ settlement-requirement u100))
        (liquidator-bounty (/ (* normalized-settlement liquidator-bounty-rate) u100))
      )
      (asserts! (>= (stx-get-balance tx-sender) normalized-settlement) err-inadequate-funds)
      (try! (stx-transfer? normalized-settlement tx-sender (as-contract tx-sender)))
      (try! (as-contract (stx-transfer? debtor-pledge tx-sender tx-sender)))
      (try! (ft-mint? lumina-rewards liquidator-bounty tx-sender))
      (map-delete outstanding-loans debtor-address)
      (map-delete loan-origination-blocks debtor-address)
      (map-delete pledged-assets debtor-address)
      (var-set treasury-reserves 
        (unwrap! (safe-addition (var-get treasury-reserves) normalized-settlement) err-arithmetic-overflow))
      (ok true))))

;; Read-only functions
(define-read-only (fetch-rewards-balance (account-address principal))
  (ok (ft-get-balance lumina-rewards account-address)))

(define-read-only (fetch-depositor-balance (account-address principal))
  (ok (default-to u0 (map-get? depositor-balances account-address))))

(define-read-only (fetch-loan-balance (account-address principal))
  (ok (default-to u0 (map-get? outstanding-loans account-address))))

(define-read-only (fetch-treasury-reserves)
  (ok (var-get treasury-reserves)))

(define-read-only (fetch-total-obligation (account-address principal))
  (let
    (
      (principal-borrowed (default-to u0 (map-get? outstanding-loans account-address)))
      (origination-block (default-to u0 (map-get? loan-origination-blocks account-address)))
      (current-block-height block-height)
      (elapsed-blocks (- current-block-height origination-block))
      (accrued-yield (unwrap! (compute-accrued-yield principal-borrowed elapsed-blocks) err-arithmetic-overflow))
    )
    (ok (+ principal-borrowed accrued-yield))))

(define-read-only (fetch-pledged-amount (account-address principal))
  (ok (default-to u0 (map-get? pledged-assets account-address))))

(define-read-only (fetch-pledge-ratio (account-address principal))
  (let
    (
      (total-obligation (unwrap! (fetch-total-obligation account-address) err-arithmetic-overflow))
      (pledged-amount (unwrap! (fetch-pledged-amount account-address) err-arithmetic-overflow))
    )
    (ok (if (is-eq total-obligation u0)
      u0
      (/ (* pledged-amount u100) total-obligation)))))

(define-read-only (verify-liquidation-eligibility (account-address principal))
  (let
    ((pledge-ratio (unwrap! (fetch-pledge-ratio account-address) err-arithmetic-overflow)))
    (ok (< pledge-ratio liquidation-trigger-ratio))))