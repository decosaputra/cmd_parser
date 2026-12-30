// Command Parser - subsistem UART Command Interface
// Nama : Deco Zahraan Saputra | NIM : 101032400150 | Kelas : TK4805
//
// Perintah ASCII, diakhiri CR atau LF (huruf besar/kecil bebas):
//   Phh  : period  (00..FF)
//   Dhhh : duty    (000..100)
//   En   : enable  (0 atau 1)
`timescale 1ns/1ps
`default_nettype none

module cmd_parser (
    input  wire       clk,
    input  wire       rst_n,      // reset asinkron, aktif LOW
    input  wire [7:0] rx_data,    // dari UART RX
    input  wire       rx_valid,   // pulsa 1 siklus
    input  wire       frame_err,  // pulsa 1 siklus
    output reg        en,         // ke PWM
    output reg  [7:0] period,     // ke PWM
    output reg  [8:0] duty,       // ke PWM
    output reg        cmd_ok,     // pulsa: perintah diterapkan
    output reg        cmd_err     // pulsa: perintah ditolak
);
    localparam [1:0] IDLE = 2'd0, ARGS = 2'd1, TERM = 2'd2, SKIP = 2'd3;
    localparam [1:0] C_PERIOD = 2'd0, C_DUTY = 2'd1, C_EN = 2'd2;

    reg [1:0]  state, cmd, left;
    reg [11:0] value;

    wire       is_term = (rx_data == 8'h0D) || (rx_data == 8'h0A);
    wire [7:0] upper   = rx_data & 8'hDF;               // huruf besar
    wire       is_num  = (rx_data >= "0") && (rx_data <= "9");
    wire       is_af   = (upper >= "A") && (upper <= "F");
    wire       is_hex  = is_num || is_af;
    wire [3:0] nibble  = is_num ? rx_data[3:0] : rx_data[3:0] + 4'd9;

    wire range_ok = (cmd == C_PERIOD) ||
                    (cmd == C_DUTY && value <= 12'h100) ||
                    (cmd == C_EN   && value <= 12'h001);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state   <= IDLE;
            cmd     <= C_PERIOD;
            left    <= 2'd0;
            value   <= 12'd0;
            en      <= 1'b0;
            period  <= 8'hFF;
            duty    <= 9'd0;
            cmd_ok  <= 1'b0;
            cmd_err <= 1'b0;
        end else begin
            cmd_ok  <= 1'b0;
            cmd_err <= 1'b0;
            if (frame_err) begin            // byte rusak: batalkan perintah
                cmd_err <= (state != SKIP);
                state   <= SKIP;
            end else if (rx_valid) begin
                case (state)
                    IDLE: begin
                        value <= 12'd0;
                        if (!is_term) begin
                            case (upper)
                                "P": begin cmd <= C_PERIOD; left <= 2'd2; state <= ARGS; end
                                "D": begin cmd <= C_DUTY;   left <= 2'd3; state <= ARGS; end
                                "E": begin cmd <= C_EN;     left <= 2'd1; state <= ARGS; end
                                default: begin cmd_err <= 1'b1; state <= SKIP; end
                            endcase
                        end
                    end
                    ARGS: begin
                        if (is_hex) begin
                            value <= {value[7:0], nibble};
                            left  <= left - 2'd1;
                            if (left == 2'd1) state <= TERM;
                        end else begin
                            cmd_err <= 1'b1;
                            state   <= is_term ? IDLE : SKIP;
                        end
                    end
                    TERM: begin
                        if (is_term && range_ok) begin
                            cmd_ok <= 1'b1;
                            case (cmd)
                                C_PERIOD: period <= value[7:0];
                                C_DUTY:   duty   <= value[8:0];
                                default:  en     <= value[0];
                            endcase
                            state <= IDLE;
                        end else begin
                            cmd_err <= 1'b1;
                            state   <= is_term ? IDLE : SKIP;
                        end
                    end
                    default: if (is_term) state <= IDLE;   // SKIP
                endcase
            end
        end
    end
endmodule

`default_nettype wire
