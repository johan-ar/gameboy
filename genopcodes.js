const c = require("./opcodes.json");

console.log(
  Object.entries(c.cb_prefixed)
    .map(([code, op]) => {
      var mnemonic = op.mnemonic.toLowerCase();

      if (mnemonic.startsWith("illegal")) {
        mnemonic = "illegal";
      }

      const im = (str = "", op = op0) => {
        if (op.immediate) return str;
        if (op.increment) return `[${str}+]`;
        if (op.decrement) return `[${str}-]`;
        return `[${str}]`;
      };

      const op0 = op.operands[0];
      const op1 = op.operands[1];

      const m = (op) => {
        if (!op) return { t: undefined, v: "._" };

        // if (["Z", "NZ", "C", "NC"].includes(op.name))
        //   return { t: "cc", v: `.${op.name}` };

        // if (op.name == "A") return { t: "a", v: ".A" };

        if (op.name == "n16") return { t: im("n16", op), v: "._" };

        if (op.name == "n8") return { t: im("n8", op), v: "._" };

        if (op.name == "HL") return { t: im("hl", op), v: `.HL` };

        if (op.name.length == 1 && "AFBCDEHL".includes(op.name))
          return { t: im("r8", op), v: `.${op.name}` };

        if (op.name.length == 2 && "AFBCDEHLSP".includes(op.name))
          return {
            t: im(op.name == "SP" ? "sp" : "r16", op),
            v: `.${op.name}`,
          };
        if (!isNaN(+op.name)) {
          return { t: "u3", v: op.name };
        }

        if (op.name == "a8")
          return { t: "[n8]", v: op.name == "a8" ? "._" : op.name };
        if (op.name == "a16")
          return { t: "[n16]", v: op.name == "a16" ? "._" : op.name };

        if (op.name.startsWith("$"))
          return { t: "n8", v: `0x${op.name.slice(1)}` };

        return { t: op.name.toLowerCase(), v: `._` };
      };

      const tt = [m(op0).t, m(op1).t].filter((v) => !!v).join(",");
      const vv = [m(op0).v, m(op1).v].filter((v) => !!v).join(",");

      return `op(${code}, .@"${mnemonic}${tt ? ` ${tt}` : ""}", ${vv})`;
    })
    .join(",\n") + ","
);
