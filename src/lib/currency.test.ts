import { describe, expect, it } from "vitest";
import { formatWalletCharge } from "./currency";

describe("wallet charge formatting", () => {
  it("formats the default analysis fee in Nigerian naira", () => {
    expect(formatWalletCharge(5)).toBe("₦5.00");
  });
});