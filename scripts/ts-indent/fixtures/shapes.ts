// Shapes the queries/ override must indent right. check.sh adds this file to
// every corpus, so each CHANGED rule is tested even when a project lacks it.
// Keep it biome-formatted: run `biome format --write` on it after edits.

// CHANGED 1: binary in an arrow body. Enter inside the object went 2 too deep.
export const isDue = (
  enabledFlagWithALongName: boolean,
  lastCheckedAt: Option.Option<number>,
): boolean =>
  enabledFlagWithALongName &&
  Option.match(lastCheckedAt, {
    onNone: () => true,
    onSome: (last) => last > 0,
  });

// CHANGED 1: a binary inside call arguments still indents its operands.
callSomethingWithAVeryLongName(
  firstConditionWithALongName &&
    secondConditionWithALongName &&
    thirdConditionThatIsAlsoQuiteLong,
);

// CHANGED 2: hugged function argument with wrapped params.
export const report = Effect.fn("Greenhouse.report")(function* (
  bedNameWithALongName: string,
  celsiusReadingValue: number,
) {
  const to = celsiusReadingValue;
  return to;
});

// CHANGED 2 guard: a function argument on its own row is not hugged. Its body
// indents from the function, not from the call.
callWithTwoFunctions(
  function (
    firstParameterWithAVeryLongName: string,
    secondParameterWithALongName: number,
  ) {
    return firstParameterWithAVeryLongName;
  },
  function () {
    return 2;
  },
);

// CHANGED 3: a one-line if does not dedent the next line.
export function guard(input: string) {
  if (input === "") return "empty";
  const trimmed = input.trim();
  if (trimmed === "")
    return "blank after a very long condition that does not fit on one line";
  return trimmed;
}

// typescript/indents.scm: type arguments indent, the closing > does not.
export class Mail extends Context.Service<
  Mail,
  { readonly send: (to: string) => Effect.Effect<void> }
>()("Mail") {}
