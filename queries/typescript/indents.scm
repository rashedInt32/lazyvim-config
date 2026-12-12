; extends

; Adds to nvim-treesitter's typescript indent query. tsx uses it too.
;
; Indent the lines inside type arguments and type parameters:
;   class Mail extends Context.Service<
;     Mail,
;     { readonly send: ... }
;   >()("Mail") {}
; The closing `>` goes back to the opening line's indent. Typing `>` first on
; a line re-indents it because lua/config/ts_indent.lua adds `0<>>` to
; indentkeys.
[
  (type_arguments)
  (type_parameters)
] @indent.begin

(type_arguments
  ">" @indent.branch @indent.end)

(type_parameters
  ">" @indent.branch @indent.end)
