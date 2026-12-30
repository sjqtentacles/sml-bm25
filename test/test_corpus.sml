(* test_corpus.sml -- the corpus model: document lengths, average length, and
   document frequencies on a fixed tiny corpus.

   The corpus (docids 0,1,2) is reused across the scoring suites:
     doc 0: the cat sat on the mat   (|d| = 6)
     doc 1: the dog sat              (|d| = 3)
     doc 2: the cat cat ran          (|d| = 4)
   so avgdl = (6 + 3 + 4) / 3 = 13/3. *)

structure CorpusTests =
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
      val () = Harness.section "corpus: counts and lengths"
      val () = Harness.checkInt "numDocs = 3" (3, B.numDocs corpus)
      val () = Harness.checkInt "docLength d0 = 6" (6, B.docLength corpus 0)
      val () = Harness.checkInt "docLength d1 = 3" (3, B.docLength corpus 1)
      val () = Harness.checkInt "docLength d2 = 4" (4, B.docLength corpus 2)
      val () = Harness.checkInt "docLength absent = 0" (0, B.docLength corpus 99)
      val () = checkApprox "avgDocLength = 13/3" (13.0 / 3.0, B.avgDocLength corpus)

      val () = Harness.section "corpus: document frequencies n(t)"
      val () = Harness.checkInt "df(the) = 3" (3, B.docFreq corpus "the")
      val () = Harness.checkInt "df(cat) = 2" (2, B.docFreq corpus "cat")
      val () = Harness.checkInt "df(sat) = 2" (2, B.docFreq corpus "sat")
      val () = Harness.checkInt "df(dog) = 1" (1, B.docFreq corpus "dog")
      val () = Harness.checkInt "df(mat) = 1" (1, B.docFreq corpus "mat")
      val () = Harness.checkInt "df(missing) = 0" (0, B.docFreq corpus "zzz")

      val () = Harness.section "corpus: last-write-wins on re-add"
      val reAdd = B.addDoc corpus 1 ["totally", "different", "tokens", "here"]
      val () = Harness.checkInt "numDocs unchanged after re-add" (3, B.numDocs reAdd)
      val () = Harness.checkInt "docLength d1 updated to 4" (4, B.docLength reAdd 1)
      val () = Harness.checkInt "df(dog) drops to 0 after re-add" (0, B.docFreq reAdd "dog")

      val () = Harness.section "corpus: empty"
      val () = checkApprox "avgDocLength [] = 0.0" (0.0, B.avgDocLength B.empty)
      val () = Harness.checkInt "numDocs [] = 0" (0, B.numDocs B.empty)

      val () = Harness.section "corpus: empty-string tokens are dropped"
      val padded = B.addDoc (B.addDoc B.empty 0 ["x", "a", "", "", ""])
                     1 ["x", "a"]
      val () = Harness.checkInt "docLength ignores empty tokens"
                 (2, B.docLength padded 0)
      val () = checkApprox "avgDocLength ignores empty tokens"
                 (2.0, B.avgDocLength padded)
      val () = Harness.checkInt "df(empty string) = 0" (0, B.docFreq padded "")
      val ranked = B.score padded { k1 = 1.2, b = 0.75 } ["x"]
      val () = Harness.checkIntList "equal documents tie in docid order"
                 ([0, 1], List.map #1 ranked)
      val () = Harness.check "equal documents score the same"
                 (case ranked of
                    [(_, s0), (_, s1)] => approx (s0, s1)
                  | _ => false)
      val () = Harness.checkInt "a document of only empty tokens has length 0"
                 (0, B.docLength (B.addDoc B.empty 7 ["", ""]) 7)
    in
      ()
    end
end
