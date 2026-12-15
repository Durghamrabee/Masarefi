
import Lean

namespace Masarefi

-- A transfer's principal is conserved; only the commission reduces cash.
theorem transfer_conservation (source destination amount fee : Int) :
    (source - amount - fee) + (destination + amount) =
      source + destination - fee := by omega

-- With enough source funds, a transfer never overdraws that source.
theorem transfer_nonnegative (source amount fee : Int)
    (h : amount + fee ≤ source) :
    0 ≤ source - amount - fee := by omega

-- The commission is the only reduction of combined IQD balances.
theorem fee_free_transfer (source destination amount : Int) :
    source - amount + (destination + amount) =
      source + destination := by omega

-- A saving reservation does not change cash; it reduces spending capacity.
def available (cash reserve commitments : Int) : Int :=
  cash - reserve - commitments

theorem reserve_delta (cash reserve commitments extra : Int) :
    available cash (reserve + extra) commitments =
      available cash reserve commitments - extra := by
  unfold available
  omega

theorem reservation_release (cash reserve commitments amount : Int) :
    available cash (reserve - amount) commitments =
      available cash reserve commitments + amount := by
  unfold available
  omega

-- Budget equals available cash divided over 30 days, clamped to zero.
def daily (free : Int) : Int := if free > 0 then free / 30 else 0

theorem daily_nonnegative (free : Int) : 0 ≤ daily free := by
  unfold daily
  split <;> omega

theorem daily_within_budget (free : Int) (h : 0 ≤ free) :
    30 * daily free ≤ free := by
  unfold daily
  split <;> omega

theorem deficit_has_zero_daily (free : Int) (h : free ≤ 0) :
    daily free = 0 := by
  unfold daily
  split <;> omega

-- Cancellation of a recorded purchase and its fee restores the original cash.
theorem reverse_purchase (cash principal fee : Int) :
    (cash - principal - fee) + principal + fee = cash := by omega

theorem reverse_sale (cash principal fee : Int) :
    (cash + principal - fee) - principal + fee = cash := by omega

theorem foreign_reversal (foreignAmount movement : Int) :
    foreignAmount + movement - movement = foreignAmount := by omega

-- A repayment must not exceed the outstanding principal.
theorem payment_remaining (original paid payment : Int)
    (h : payment ≤ original - paid) :
    0 ≤ original - (paid + payment) := by omega

end Masarefi
