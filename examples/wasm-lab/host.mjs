import { readFileSync } from 'node:fs';

const logs = [];
const imports = {
    env: {
        host_log: (value) => logs.push(value >>> 0),
    },
};

const bytes = readFileSync(process.argv[2]);
const module = new WebAssembly.Module(bytes);
const declaredImports = WebAssembly.Module.imports(module);
if (
    declaredImports.length !== 1
    || declaredImports[0].module !== 'env'
    || declaredImports[0].name !== 'host_log'
    || declaredImports[0].kind !== 'function'
) {
    throw new Error('expected only the env.host_log function import');
}
const expectedExports = [
    'memory',
    '__wasm_call_ctors',
    'blood_alloc',
    'blood_free',
    '__blood_last_trap_ptr',
    'wasmlab_sum',
    'wasmlab_fill',
    'wasmlab_report',
    'wasmlab_divide',
];
const exportedNames = WebAssembly.Module.exports(module).map((item) => item.name);
if (
    exportedNames.length !== expectedExports.length
    || !expectedExports.every((name) => exportedNames.includes(name))
) {
    throw new Error(`unexpected exports: ${exportedNames.join(', ')}`);
}

const instance = await WebAssembly.instantiate(module, imports);
const e = instance.exports;

function alloc(size) {
    const ptr = e.blood_alloc(size, 16) >>> 0;
    if (ptr === 0) throw new Error(`allocation failed for ${size} bytes`);
    return ptr;
}

e.__wasm_call_ctors();

const inputPtr = alloc(3);
new Uint8Array(e.memory.buffer, inputPtr, 3).set([65, 66, 67]);
console.log(`sum ${e.wasmlab_sum(inputPtr, 3)}`);

const outputPtr = alloc(4);
const written = e.wasmlab_fill(outputPtr, 4, 10);
const output = Array.from(new Uint8Array(e.memory.buffer, outputPtr, 4));
console.log(`fill ${written} [${output.join(', ')}]`);

e.wasmlab_report(42);
console.log(`logs [${logs.join(', ')}]`);

e.blood_free(inputPtr, 3);
e.blood_free(outputPtr, 4);

const beforeBytes = e.memory.buffer.byteLength;
const staleView = new Uint8Array(e.memory.buffer);
const growSize = beforeBytes + 65536;
const growPtr = alloc(growSize);
const grew = e.memory.buffer.byteLength > beforeBytes;
const oldViewDetached = staleView.length === 0;
console.log(`grow ${grew ? 1 : 0} ${oldViewDetached ? 1 : 0}`);
e.blood_free(growPtr, growSize);

const quotient = e.wasmlab_divide(9, 3);
let divideTrapped = 0;
try {
    e.wasmlab_divide(9, 0);
} catch (error) {
    if (error instanceof WebAssembly.RuntimeError && error.message.includes('unreachable')) {
        divideTrapped = 1;
    }
}
console.log(`divide ${quotient} ${divideTrapped}`);
