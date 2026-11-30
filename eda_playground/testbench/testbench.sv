`timescale 1ns/1ps

module tb_dsd8_cpu_all_8waves;

    parameter SAMPLES_PER_WAVE = 48;
    parameter TOTAL_SAMPLES = 384;

    reg clk = 0;
    reg rst_n = 0;

    wire [8:0] imem_addr;
    wire [15:0] imem_data;

    wire [7:0] io_port;
    wire [7:0] io_wdata;
    wire [7:0] io_rdata;

    wire io_rd;
    wire io_wr;
    wire io_ready;

    wire [7:0] leds;
    wire [7:0] seg_value;
    wire [7:0] seg_enable;

    wire [7:0] periph_port;
    wire [7:0] periph_wdata;
    wire [7:0] periph_rdata;

    wire periph_rd;
    wire periph_wr;
    wire periph_ready;

    wire halted;
    wire retire;

    wire [8:0] retire_pc;
    wire [15:0] retire_ir;

    wire retire_rf_we;
    wire retire_mem_we;

    wire [2:0] retire_rf_addr;

    wire [7:0] retire_rf_data;
    wire [7:0] retire_mem_addr;
    wire [7:0] retire_mem_data;

    wire [3:0] retire_flags;

    reg [15:0] demo_rom [0:511];

    reg [2:0] current_wave;
    reg [7:0] sample_log [0:383];

    integer cycles = 0;
    integer errors = 0;
    integer samples_seen = 0;

    integer p;
    integer w;
    integer i;

    // Clock generation
    always #5 clk = ~clk;


    // =====================================
    // DSD-8 PROCESSOR
    // =====================================

    dsd8_cpu cpu (
        .clk(clk),
        .rst_n(rst_n),

        .imem_addr(imem_addr),
        .imem_data(imem_data),

        .io_port(io_port),
        .io_wdata(io_wdata),
        .io_rdata(io_rdata),

        .io_rd(io_rd),
        .io_wr(io_wr),
        .io_ready(io_ready),

        .halted(halted),
        .retire(retire),

        .retire_pc(retire_pc),
        .retire_ir(retire_ir),

        .retire_rf_we(retire_rf_we),
        .retire_rf_addr(retire_rf_addr),
        .retire_rf_data(retire_rf_data),

        .retire_mem_we(retire_mem_we),
        .retire_mem_addr(retire_mem_addr),
        .retire_mem_data(retire_mem_data),

        .retire_flags(retire_flags)
    );


    // =====================================
    // PROGRAM ROM
    // =====================================

    assign imem_data = demo_rom[imem_addr];

    initial begin

        for (i = 0; i < 512; i = i + 1)
            demo_rom[i] = 16'h0000;

        p = 0;

        // Set DDS frequency word = 0x0810

        demo_rom[p] = 16'h1210;  // LDI R1, 0x10
        p = p + 1;

        demo_rom[p] = 16'hE351;  // OUT 0x51, R1
        p = p + 1;

        demo_rom[p] = 16'h1208;  // LDI R1, 0x08
        p = p + 1;

        demo_rom[p] = 16'hE352;  // OUT 0x52, R1
        p = p + 1;


        // Test all eight DDS waveforms

        for (w = 0; w < 8; w = w + 1) begin

            // Enable DDS and select waveform
            demo_rom[p] = 16'h1080 | w;
            p = p + 1;

            // Write DDS control register 0x50
            demo_rom[p] = 16'hE150;
            p = p + 1;

            // Read 48 samples from DDS register 0x53
            for (i = 0; i < SAMPLES_PER_WAVE; i = i + 1) begin

                demo_rom[p] = 16'hE453;
                p = p + 1;

            end

        end

        // Stop processor
        demo_rom[p] = 16'hF000;

    end


    // =====================================
    // I/O BUS
    // =====================================

    io_bus bus (

        .clk(clk),
        .rst_n(rst_n),

        .io_port(io_port),
        .io_wdata(io_wdata),
        .io_rdata(io_rdata),

        .io_rd(io_rd),
        .io_wr(io_wr),
        .io_ready(io_ready),

        .switches(8'h00),
        .buttons(5'h00),

        .leds(leds),

        .seg_value(seg_value),
        .seg_enable(seg_enable),

        .periph_port(periph_port),
        .periph_wdata(periph_wdata),
        .periph_rdata(periph_rdata),

        .periph_rd(periph_rd),
        .periph_wr(periph_wr),
        .periph_ready(periph_ready)

    );


    // =====================================
    // PERIPHERALS + DDS
    // =====================================

    dsd8_ref_peripherals peripherals (

        .clk(clk),
        .rst_n(rst_n),

        .periph_port(periph_port),
        .periph_wdata(periph_wdata),
        .periph_rdata(periph_rdata),

        .periph_rd(periph_rd),
        .periph_wr(periph_wr),
        .periph_ready(periph_ready)

    );


    // =====================================
    // SAMPLE CAPTURE AND VERIFICATION
    // =====================================

    always @(posedge clk) begin

        if (!rst_n) begin

            cycles = 0;
            samples_seen = 0;
            errors = 0;
            current_wave = 0;

        end
        else begin

            cycles = cycles + 1;

            // Detect waveform selection
            if (periph_wr && periph_port == 8'h50)
                current_wave = periph_wdata[2:0];


            // Detect completed CPU sample read
            if (retire && retire_ir == 16'hE453) begin

                if (!retire_rf_we || retire_rf_addr != 3'd2) begin

                    $display("ERROR: Sample was not written into R2");
                    errors = errors + 1;

                end

                if (samples_seen < TOTAL_SAMPLES)
                    sample_log[samples_seen] = retire_rf_data;

                $display(
                    "WAVE=%0d SAMPLE=%0d VALUE=%0d HEX=%02h PHASE=%0d",
                    current_wave,
                    samples_seen,
                    retire_rf_data,
                    retire_rf_data,
                    peripherals.u_dds.phase
                );

                samples_seen = samples_seen + 1;

            end

        end

    end


    // =====================================
    // MAIN TEST
    // =====================================

    initial begin

        $dumpfile("dsd8_cpu_all_8waves.vcd");
        $dumpvars(0, tb_dsd8_cpu_all_8waves);

        $display("");
        $display("======================================");
        $display(" DSD-8 CPU + 8 WAVEFORM DDS TEST");
        $display("======================================");

        // Keep processor in reset
        repeat (4) @(posedge clk);

        // Release reset safely
        @(negedge clk);
        rst_n = 1;

        // Wait for CPU halt or timeout
        wait(halted || cycles >= 10000);

        #2;

        $display("");
        $display("======================================");
        $display(" SIMULATION RESULTS");
        $display("======================================");

        $display("CPU HALTED       = %0d", halted);
        $display("TOTAL CYCLES     = %0d", cycles);
        $display("SAMPLES CAPTURED = %0d", samples_seen);
        $display("ERRORS           = %0d", errors);

        if (!halted) begin
            $display("ERROR: CPU DID NOT HALT");
            errors = errors + 1;
        end

        if (samples_seen != TOTAL_SAMPLES) begin
            $display(
                "ERROR: Expected %0d samples, received %0d",
                TOTAL_SAMPLES,
                samples_seen
            );
            errors = errors + 1;
        end

        if (halted && samples_seen == TOTAL_SAMPLES && errors == 0)
            $display("CPU + DDS TEST: PASS");
        else
            $display("CPU + DDS TEST: FAIL (%0d errors)", errors);

        $display("======================================");

        #10;
        $finish;

    end

endmodule
