; Replaces nvim-treesitter's queries/ecma/indents.scm for javascript,
; typescript and tsx. A query file without an extends modeline is the base
; query, and the config dir comes first on runtimepath, so this file wins.
;
; Copied from nvim-treesitter 610734c. The upstream file last changed in
; 40cca05b, sha256 f1d506f5dd8079717187afb84e9c9cac951de3496f4dbbdae8750cd01c2740d5.
; scripts/ts-indent/check.sh warns when the upstream file changes. Then copy
; it here again and apply the three changes marked CHANGED.
;
; The changes make Enter indent the way biome and prettier format:
;   1. binary_expression does not add a level when its parent already did.
;   2. A function argument with wrapped params indents its body once.
;   3. A one-line `if (c) stmt;` does not dedent the next line.
; Changes 2 and 3 use #same-row?, from lua/config/ts_indent.lua.

[
  (arguments)
  (array)
  (class_body)
  (export_clause)
  (formal_parameters)
  (named_imports)
  (object)
  (object_pattern)
  (parenthesized_expression)
  (return_statement)
  (statement_block)
  (switch_case)
  (switch_default)
  (switch_statement)
  (template_substitution)
  (ternary_expression)
] @indent.begin

; CHANGED 1. Upstream has (binary_expression) in the list above. The formatters
; indent a broken binary once, from its container. An arrow body, an `=` value
; and an outer binary already add that level, so the binary adds none there.
; Before, an arrow body `a &&` on its own line, then `Option.match(x, {`,
; put each line inside the object 2 spaces too deep.
((binary_expression) @indent.begin
  (#not-has-parent? @indent.begin
    arrow_function variable_declarator assignment_expression binary_expression))

(arguments
  (call_expression) @indent.begin)

; CHANGED 2. New rule. In `Effect.fn("x")(function* (\n  a,\n) {`, the `(` of
; the call already indents the body. The params wrap, so `{` starts on a later
; row and the body block adds a second level. The dedent cancels it. When `{`
; is on the same row as `(`, the row is counted once and no dedent is needed.
(arguments
  "(" @_open
  [
    (function_expression
      body: (statement_block) @indent.dedent)
    (generator_function
      body: (statement_block) @indent.dedent)
    (arrow_function
      body: (statement_block) @indent.dedent)
  ] @_fn
  (#same-row? @_open @_fn)
  (#not-same-row? @_fn @indent.dedent))

(binary_expression
  (call_expression) @indent.begin)

(expression_statement
  (call_expression) @indent.begin)

(arrow_function
  body: (_) @_body
  (#not-kind-eq? @_body "statement_block")) @indent.begin

(assignment_expression
  right: (_) @_right
  (#not-kind-eq? @_right "arrow_function")) @indent.begin

(variable_declarator
  value: (_) @_value
  (#not-kind-eq? @_value "arrow_function" "call_expression")) @indent.begin

(arguments
  ")" @indent.end)

(object
  "}" @indent.end)

(statement_block
  "}" @indent.end)

[
  (arguments
    (object))
  ")"
  "}"
  "]"
] @indent.branch

(statement_block
  "{" @indent.branch)

((parenthesized_expression
  "("
  (_)
  ")" @indent.end) @_outer
  (#not-has-parent? @_outer if_statement))

[
  "}"
  "]"
] @indent.end

(template_string) @indent.ignore

[
  (comment)
  (ERROR)
] @indent.auto

; CHANGED 3. Upstream has no #same-row? line. For `if (c)\n  stmt;` the rule
; indents stmt, then dedents the line after it. For a one-line
; `if (c) return x;` the if adds nothing, so the dedent took a level from the
; next line.
(if_statement
  consequence: (_) @indent.dedent
  (#not-kind-eq? @indent.dedent statement_block)
  (#not-same-row? @indent.dedent @indent.begin)) @indent.begin
