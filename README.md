# Signed Booth multiplier verification

**1,067 / 1,067 products matched** the signed 32-bit reference.

## How the test works

The first case targets a bug in the original 16-bit datapath. Subtracting −32768 from zero requires +32768, which overflows a signed 16-bit accumulator. The corrected design sign-extends the multiplicand and uses a 17-bit accumulator and ALU. The low 16 accumulator bits and Q form the product.

The bench checks four directed examples, all 64 pairs from eight boundary values and 999 pseudorandom pairs with initial seed 412. It checks reset, rejects unknown results and enforces a 55-cycle timeout. The controller holds `done` high until reset, so each transaction starts with a reset. The regression samples the input space.

## Timing diagram

![Signed Booth multiplier verification control signals](waveform.svg)

The first operation is −32768 × 1. The controller loads the accumulator on `ldA` and shifts on `sftA`. At `done`, the expected product is `0xFFFF8000`.

[Simulation log](results.txt) · [VCD trace](trace.vcd) · [RTL](rtl.v) · [Self-checking testbench](tb.sv)

## Reproduce the run

Run from the repository root with Icarus Verilog. Python 3 is only needed to redraw the diagram.

```sh
iverilog -g2012 -s verify -o sim.vvp rtl.v tb.sv
vvp sim.vvp
python render.py 420
```

A failed check stops the simulation with a fatal error. The VCD captures the opening transactions. Open it in GTKWave for bus values. The diagram shows single-bit signals for the first 420 ns.

