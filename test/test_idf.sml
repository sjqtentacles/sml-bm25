(* test_idf.sml -- the BM25 inverse-document-frequency weight.

   idf(t) = ln( (N - n(t) + 0.5) / (n(t) + 0.5) + 1 ).

   On the shared 3-doc corpus the closed-form values are (computed by hand and
   confirmed numerically):
     n=3 ("the") -> ln( (3-3+0.5)/(3+0.5) + 1 ) = ln(1.142857...) = 0.13353139...
     n=2 ("cat") -> ln( (3-2+0.5)/(2+0.5) + 1 ) = ln(1.6)        = 0.47000363...
     n=1 ("mat") -> ln( (3-1+0.5)/(1+0.5) + 1 ) = ln(2.666...)   = 0.98082925...
   The key qualitative property is that idf is strictly *decreasing* in n(t):
   rarer terms weigh more. *)

structure IdfTests =
struct
  open Support
  structure B = Bm25

  val corpus =
    let
      val i0 = B.addDoc B.empty 0 ["the", "cat", "sat", "on", "the", "mat"]
      val i1 = B.addDoc i0 1 ["the", "dog", "sat"]
      val i2 = B.addDoc i1 2 ["the", "cat", "cat", "ran"]
    in
      i2
    end

  fun run () =
    let
      val () = Harness.section "idf: closed-form values"
      val () = checkApprox "idf(the), n=3" (0.13353139262452257, B.idf corpus "the")
      val () = checkApprox "idf(cat), n=2" (0.47000362924573563, B.idf corpus "cat")
      val () = checkApprox "idf(sat), n=2" (0.47000362924573563, B.idf corpus "sat")
      val () = checkApprox "idf(mat), n=1" (0.9808292530117263, B.idf corpus "mat")

      val () = Harness.section "idf: monotonic decreasing in document frequency"
      val iThe = B.idf corpus "the"   (* n = 3 *)
      val iCat = B.idf corpus "cat"   (* n = 2 *)
      val iMat = B.idf corpus "mat"   (* n = 1 *)
      val () = Harness.check "idf(n=1) > idf(n=2)" (iMat > iCat)
      val () = Harness.check "idf(n=2) > idf(n=3)" (iCat > iThe)
      val () = Harness.check "idf stays nonnegative for n<=N" (iThe >= 0.0)
      val () = checkApprox "equal-df terms share idf" (B.idf corpus "cat", B.idf corpus "sat")
    in
      ()
    end
end
