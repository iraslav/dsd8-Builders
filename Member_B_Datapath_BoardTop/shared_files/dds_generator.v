// dds_generator.v -- 16-bit DDS phase accumulator with eight 8-bit waveforms.
// waveform codes: 0 sine, 1 square, 2 triangle, 3 rising saw,
//                 4 falling saw, 5 25%-duty pulse, 6 8-step staircase,
//                 7 pseudo-random noise (8-bit LFSR).
module dds_generator (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        enable,
    input  wire [2:0]  waveform,
    input  wire [15:0] frequency_word,
    output reg  [7:0]  sample
);
    reg [15:0] phase;
    reg [7:0]  noise_lfsr;
    reg [7:0]  sine_lut [0:15];
    wire [3:0] sine_index = phase[15:12];
    wire [7:0] ramp = {phase[14:8], 1'b0};

    initial begin
        // 16-point unsigned sine LUT, centred near 128.
        sine_lut[ 0]=8'd128; sine_lut[ 1]=8'd176;
        sine_lut[ 2]=8'd218; sine_lut[ 3]=8'd245;
        sine_lut[ 4]=8'd255; sine_lut[ 5]=8'd245;
        sine_lut[ 6]=8'd218; sine_lut[ 7]=8'd176;
        sine_lut[ 8]=8'd128; sine_lut[ 9]=8'd80;
        sine_lut[10]=8'd38;  sine_lut[11]=8'd11;
        sine_lut[12]=8'd0;   sine_lut[13]=8'd11;
        sine_lut[14]=8'd38;  sine_lut[15]=8'd80;
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            phase     <= 16'h0000;
            noise_lfsr <= 8'hA5;
        end else if (enable) begin
            phase <= phase + frequency_word;
            // x^8 + x^6 + x^5 + x^4 + 1 maximal-length LFSR feedback.
            noise_lfsr <= {noise_lfsr[6:0],
                           noise_lfsr[7] ^ noise_lfsr[5] ^
                           noise_lfsr[4] ^ noise_lfsr[3]};
        end
    end

    always @(*) begin
        case (waveform)
            3'd0: sample = sine_lut[sine_index];
            3'd1: sample = phase[15] ? 8'hFF : 8'h00;
            3'd2: sample = phase[15] ? (8'hFF - ramp) : ramp;
            3'd3: sample = phase[15:8];
            3'd4: sample = 8'hFF - phase[15:8];
            3'd5: sample = (phase[15:14] == 2'b00) ? 8'hFF : 8'h00;
            3'd6: begin
                case (phase[15:13])
                    3'd0: sample = 8'd0;
                    3'd1: sample = 8'd36;
                    3'd2: sample = 8'd73;
                    3'd3: sample = 8'd109;
                    3'd4: sample = 8'd146;
                    3'd5: sample = 8'd182;
                    3'd6: sample = 8'd219;
                    3'd7: sample = 8'd255;
                endcase
            end
            3'd7: sample = noise_lfsr;
            default: sample = 8'h80;
        endcase
    end
endmodule
