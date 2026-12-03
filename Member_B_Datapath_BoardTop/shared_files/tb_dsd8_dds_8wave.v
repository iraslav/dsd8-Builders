`timescale 1ns/1ps
// End-to-end DSD-8 -> io_bus -> reference peripherals -> DDS demo.
// Load tb/data/dds_demo.hex as the instruction image.
module tb_dsd8_dds_8wave;
    reg clk=0, rst_n=0;
    wire [8:0] imem_addr;
    wire [15:0] imem_data;
    wire [7:0] io_port, io_wdata, io_rdata;
    wire io_rd, io_wr, io_ready;
    wire [7:0] leds, seg_value, seg_enable;
    wire [7:0] periph_port, periph_wdata, periph_rdata;
    wire periph_rd, periph_wr, periph_ready;
    wire halted, retire;
    wire [8:0] retire_pc;
    wire [15:0] retire_ir;
    wire retire_rf_we, retire_mem_we;
    wire [2:0] retire_rf_addr;
    wire [7:0] retire_rf_data, retire_mem_addr, retire_mem_data;
    wire [3:0] retire_flags;
    integer cycles=0, errors=0, samples_seen=0;
    reg sample_seen=0;
    reg [7:0] sample_from_cpu=0;

    always #5 clk=~clk;

    dsd8_cpu cpu (
        .clk(clk), .rst_n(rst_n), .imem_addr(imem_addr), .imem_data(imem_data),
        .io_port(io_port), .io_wdata(io_wdata), .io_rdata(io_rdata),
        .io_rd(io_rd), .io_wr(io_wr), .io_ready(io_ready),
        .halted(halted), .retire(retire), .retire_pc(retire_pc), .retire_ir(retire_ir),
        .retire_rf_we(retire_rf_we), .retire_rf_addr(retire_rf_addr), .retire_rf_data(retire_rf_data),
        .retire_mem_we(retire_mem_we), .retire_mem_addr(retire_mem_addr),
        .retire_mem_data(retire_mem_data), .retire_flags(retire_flags)
    );

    // Small program ROM embedded in this testbench so EDA Playground
    // needs no separate .hex upload. The matching hex file is also supplied.
    reg [15:0] demo_rom [0:511];
    integer k;
    initial begin
        for (k=0; k<512; k=k+1) demo_rom[k] = 16'h0000;
        // Configure 16-bit DDS frequency tuning word = 0x0810.
        demo_rom[0] = 16'h1210; // LDI R1, 0x10
        demo_rom[1] = 16'hE351; // OUT R1, 0x51 (FTW low)
        demo_rom[2] = 16'h1208; // LDI R1, 0x08
        demo_rom[3] = 16'hE352; // OUT R1, 0x52 (FTW high)
        // For each waveform: enable/select, allow phase to advance, read sample.
        for (k=0; k<8; k=k+1) begin
            demo_rom[4 + k*9] = 16'h1080 | k; // LDI R0, 0x80 | waveform
            demo_rom[5 + k*9] = 16'hE150;     // OUT R0, 0x50 (DDS control)
            demo_rom[6 + k*9] = 16'h0000;     // NOP
            demo_rom[7 + k*9] = 16'h0000;     // NOP
            demo_rom[8 + k*9] = 16'h0000;     // NOP
            demo_rom[9 + k*9] = 16'h0000;     // NOP
            demo_rom[10 + k*9] = 16'h0000;    // NOP
            demo_rom[11 + k*9] = 16'hE453;    // IN R2, 0x53 (sample)
            demo_rom[12 + k*9] = 16'h0000;    // NOP
        end
        demo_rom[76] = 16'hF000; // HLT
    end
    assign imem_data = demo_rom[imem_addr];

    io_bus bus (
        .clk(clk), .rst_n(rst_n), .io_port(io_port), .io_wdata(io_wdata),
        .io_rdata(io_rdata), .io_rd(io_rd), .io_wr(io_wr), .io_ready(io_ready),
        .switches(8'h00), .buttons(5'h00), .leds(leds),
        .seg_value(seg_value), .seg_enable(seg_enable),
        .periph_port(periph_port), .periph_wdata(periph_wdata),
        .periph_rdata(periph_rdata), .periph_rd(periph_rd),
        .periph_wr(periph_wr), .periph_ready(periph_ready)
    );

    dsd8_ref_peripherals peripherals (
        .clk(clk), .rst_n(rst_n), .periph_port(periph_port),
        .periph_wdata(periph_wdata), .periph_rdata(periph_rdata),
        .periph_rd(periph_rd), .periph_wr(periph_wr), .periph_ready(periph_ready)
    );

    always @(posedge clk) begin
        if (rst_n) begin
            cycles <= cycles + 1;
            if (retire && retire_ir == 16'hE453) begin
                if (!retire_rf_we || retire_rf_addr != 3'd2) begin
                    $display("ERROR: IN did not write R2"); errors <= errors + 1;
                end
                sample_from_cpu <= retire_rf_data;
                sample_seen <= 1'b1;
                samples_seen <= samples_seen + 1;
                $display("CPU DDS sample %0d: %0d (0x%02x)", samples_seen, retire_rf_data, retire_rf_data);
            end
        end
    end

    initial begin
        $dumpfile("dds_demo.vcd");
        $dumpvars(0,tb_dsd8_dds_8wave);
        repeat (4) @(posedge clk); rst_n=1;
        wait(halted || cycles>2000);
        #2;
        if (!halted) begin $display("ERROR: processor did not halt"); errors=errors+1; end
        if (!sample_seen) begin $display("ERROR: CPU never captured DDS sample"); errors=errors+1; end
        if (samples_seen != 8) begin $display("ERROR: expected 8 CPU sample reads, got %0d", samples_seen); errors=errors+1; end
        if (errors==0) $display("TESTBENCH: PASS");
        else $display("TESTBENCH: FAIL (%0d errors)",errors);
        $finish;
    end
endmodule
