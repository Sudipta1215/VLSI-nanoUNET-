`timescale 1ns / 1ps

module tb_unet;

    localparam int H = 8;
    localparam int W = 8;

    logic clk;
    logic rst;
    logic valid_in;
    logic valid_out;

    logic signed [15:0] img  [0:H-1][0:W-1][0:2];
    logic signed [15:0] W1   [0:3][0:2][0:2][0:2];
    logic signed [15:0] W2   [0:7][0:3][0:2][0:2];
    logic signed [15:0] Wout [0:0][0:7];
    logic signed [15:0] mask [0:H-1][0:W-1];

    // DUT
    unet_attention_q4_12 #(.H(H), .W(W)) dut (
        .clk(clk),
        .rst(rst),
        .valid_in(valid_in),
        .img(img),
        .W1(W1),
        .W2(W2),
        .Wout(Wout),
        .mask(mask),
        .valid_out(valid_out)
    );

    // Clock
    always #5 clk = ~clk;

    // ==========================
    // TEST SEQUENCE
    // ==========================
    initial begin
        integer i, j, c, x, y, o;

        clk = 0;
        rst = 1;
        valid_in = 0;

        // --------------------------
        // Initialize IMAGE
        // --------------------------
        for (i=0;i<H;i++)
            for (j=0;j<W;j++)
                for (c=0;c<3;c++)
                    img[i][j][c] = (i*16 + j*16 + c*8) <<< 4;

        // --------------------------
        // Initialize W1
        // --------------------------
        for (o=0;o<4;o++)
            for (c=0;c<3;c++)
                for (x=0;x<3;x++)
                    for (y=0;y<3;y++)
                        W1[o][c][x][y] = 16'sd32;

        // --------------------------
        // Initialize W2
        // --------------------------
        for (o=0;o<8;o++)
            for (c=0;c<4;c++)
                for (x=0;x<3;x++)
                    for (y=0;y<3;y++)
                        W2[o][c][x][y] = 16'sd16;

        // --------------------------
        // Initialize Wout
        // --------------------------
        for (c=0;c<8;c++)
            Wout[0][c] = 16'sd64;

        // --------------------------
        // Reset release
        // --------------------------
        #20 rst = 0;

        // --------------------------
        // Fire inference
        // --------------------------
        #10 valid_in = 1;
        #10 valid_in = 0;

        // Allow combinational settle
        #20;

        // --------------------------
        // PRINT OUTPUTS
        // --------------------------
        if (valid_out) begin
            $display("\n===== SELECTED MASK VALUES =====");
            $display("mask[0][0] = %d", mask[0][0]);
            $display("mask[0][7] = %d", mask[0][7]);
            $display("mask[7][0] = %d", mask[7][0]);
            $display("mask[7][7] = %d", mask[7][7]);
            $display("mask[4][4] = %d", mask[4][4]);

            $display("\n===== CENTER 4x4 REGION =====");
            for (i=2;i<6;i++) begin
                for (j=2;j<6;j++)
                    $write("%6d ", mask[i][j]);
                $write("\n");
            end
        end else begin
            $display("ERROR: valid_out not asserted");
        end

        #20 $finish;
    end

endmodule