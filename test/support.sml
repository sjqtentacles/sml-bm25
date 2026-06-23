(* support.sml -- shared helpers for the sml-bm25 tests.

   Every BM25 weight is floating point, so comparisons go through an explicit
   epsilon (`approx`) rather than string or structural equality: `Real.toString`
   differs between MLton and Poly/ML, and the closed-form expectations only
   match up to rounding. A loose `eps` (1e-9) pins the algebraic identities. *)

structure Support =
struct
  val eps = 1E~9

  fun approx (a, b) = Real.abs (a - b) <= eps

  (* approx with a caller-supplied tolerance. *)
  fun approxTol tol (a, b) = Real.abs (a - b) <= tol

  fun checkApprox name (expected, actual) =
    Harness.check name (approx (expected, actual))

  fun checkApproxTol tol name (expected, actual) =
    Harness.check name (approxTol tol (expected, actual))
end
