(* demo.sml

   A tour of `sml-bm25`: build a tiny document corpus on top of the vendored
   `sml-invertedindex`, then rank it against a few queries with Okapi BM25. The
   output is byte-identical across MLton and Poly/ML (fixed-decimal formatting,
   deterministic ordering).

   Build and run with `make example`. *)

structure B = Bm25

(* Real formatting that is byte-identical across compilers (fixed decimals;
   always includes a decimal point). *)
fun fmt k x = Real.fmt (StringCvt.FIX (SOME k)) x
fun line s = print (s ^ "\n")

(* A small document collection: docid -> title text (tokenized on spaces by
   hand for the demo). *)
val docTitles =
  [ (0, "the quick brown fox jumps over the lazy dog")
  , (1, "the lazy dog sleeps in the warm sun")
  , (2, "a quick brown fox is a clever fox")
  , (3, "brown bears and brown foxes roam the brown hills")
  , (4, "the sun is warm and the sky is clear") ]

fun tokenize s = String.tokens (fn c => c = #" ") s

val corpus =
  List.foldl (fn ((id, text), idx) => B.addDoc idx id (tokenize text))
    B.empty docTitles

val params : B.params = { k1 = 1.2, b = 0.75 }

fun showRanking (label, terms) =
  let
    val ranked = B.score corpus params terms
    val () = line ("Query: \"" ^ String.concatWith " " terms ^ "\"  (" ^ label ^ ")")
    val () =
      List.app
        (fn (d, s) =>
           let
             val title =
               case List.find (fn (i, _) => i = d) docTitles of
                 SOME (_, t) => t
               | NONE => "?"
           in
             line ("  doc " ^ Int.toString d ^ "  score " ^ fmt 4 s ^ "  | " ^ title)
           end)
        ranked
    val () = if List.null ranked then line "  (no documents matched)" else ()
    val () = line ""
  in
    ()
  end

val () = line "=== sml-bm25 demo ============================================="
val () = line ""
val () = line ("Indexed " ^ Int.toString (B.numDocs corpus) ^ " documents on top of sml-invertedindex.")
val () = line ("  avg document length = " ^ fmt 4 (B.avgDocLength corpus) ^ " tokens")
val () = line ("  k1 = " ^ fmt 2 (#k1 params) ^ ", b = " ^ fmt 2 (#b params))
val () = line ""

val () = line "Inverse document frequencies (rarer terms weigh more)"
val () =
  List.app
    (fn t => line ("  idf(" ^ t ^ ") = " ^ fmt 4 (B.idf corpus t)
                   ^ "   (df = " ^ Int.toString (B.docFreq corpus t) ^ ")"))
    ["the", "brown", "fox", "warm", "bears"]
val () = line ""

val () = showRanking ("brown documents", ["brown"])
val () = showRanking ("multi-term", ["quick", "brown", "fox"])
val () = showRanking ("warm sun", ["warm", "sun"])
val () = showRanking ("no match", ["unicorn"])

val () = line "==============================================================="
