const op = require("./opcodes.json");

Object.entries(op.unprefixed).forEach(([code, op]) => {
  console.log(code, op.mnemonic.toLowerCase(), `len: ${op.bytes}`);
  if ((code & 0x0f) == 0xf) console.log();
});
