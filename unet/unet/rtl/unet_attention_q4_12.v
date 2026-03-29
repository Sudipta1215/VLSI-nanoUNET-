`timescale 1ns / 1ps

module unet_attention_q4_12 #(
    parameter int H = 8,
    parameter int W = 8
)(
    input  logic clk,
    input  logic rst,
    input  logic valid_in,

    input  logic signed [15:0] img  [0:H-1][0:W-1][0:2],

    input  logic signed [15:0] W1   [0:3][0:2][0:2][0:2],
    input  logic signed [15:0] W2   [0:7][0:3][0:2][0:2],
    input  logic signed [15:0] Wout [0:0][0:7],

    output logic signed [15:0] mask [0:H-1][0:W-1],
    output logic valid_out
);

    // =========================
    // Stage 1: Conv3x3 (3?4)
    // =========================
    logic signed [15:0] enc1 [0:H-1][0:W-1][0:3];

    always_comb begin
        integer i,j,o,c,x,y;
        for (i=0;i<H;i++)
            for (j=0;j<W;j++)
                for (o=0;o<4;o++)
                    enc1[i][j][o] = 0;

        for (i=1;i<H-1;i++)
            for (j=1;j<W-1;j++)
                for (o=0;o<4;o++) begin
                    logic signed [47:0] acc;
                    acc = 0;
                    for (c=0;c<3;c++)
                        for (x=0;x<3;x++)
                            for (y=0;y<3;y++)
                                acc += img[i+x-1][j+y-1][c] * W1[o][c][x][y];
                    acc = acc >>> 12;
                    enc1[i][j][o] = acc[47] ? 0 : acc[15:0];
                end
    end

    // =========================
    // Stage 2: MaxPool 2×2
    // =========================
    logic signed [15:0] pool1 [0:H/2-1][0:W/2-1][0:3];

    always_comb begin
        integer i,j,c;
        for (i=0;i<H/2;i++)
            for (j=0;j<W/2;j++)
                for (c=0;c<4;c++) begin
                    pool1[i][j][c] =
                        (enc1[2*i][2*j][c]   > enc1[2*i][2*j+1][c]) ?
                        ((enc1[2*i][2*j][c] > enc1[2*i+1][2*j][c]) ?
                          ((enc1[2*i][2*j][c] > enc1[2*i+1][2*j+1][c]) ?
                            enc1[2*i][2*j][c] : enc1[2*i+1][2*j+1][c]) :
                          ((enc1[2*i+1][2*j][c] > enc1[2*i+1][2*j+1][c]) ?
                            enc1[2*i+1][2*j][c] : enc1[2*i+1][2*j+1][c]))
                        :
                        ((enc1[2*i][2*j+1][c] > enc1[2*i+1][2*j][c]) ?
                          ((enc1[2*i][2*j+1][c] > enc1[2*i+1][2*j+1][c]) ?
                            enc1[2*i][2*j+1][c] : enc1[2*i+1][2*j+1][c]) :
                          ((enc1[2*i+1][2*j][c] > enc1[2*i+1][2*j+1][c]) ?
                            enc1[2*i+1][2*j][c] : enc1[2*i+1][2*j+1][c]));
                end
    end

    // =========================
    // Stage 3: Conv3x3 (4?8)
    // =========================
    logic signed [15:0] enc2 [0:H/2-1][0:W/2-1][0:7];

    always_comb begin
        integer i,j,o,c,x,y;
        for (i=0;i<H/2;i++)
            for (j=0;j<W/2;j++)
                for (o=0;o<8;o++)
                    enc2[i][j][o] = 0;

        for (i=1;i<H/2-1;i++)
            for (j=1;j<W/2-1;j++)
                for (o=0;o<8;o++) begin
                    logic signed [47:0] acc;
                    acc = 0;
                    for (c=0;c<4;c++)
                        for (x=0;x<3;x++)
                            for (y=0;y<3;y++)
                                acc += pool1[i+x-1][j+y-1][c] * W2[o][c][x][y];
                    acc = acc >>> 12;
                    enc2[i][j][o] = acc[47] ? 0 : acc[15:0];
                end
    end

    // =========================
    // Stage 4: Attention Gate
    // =========================
    logic signed [15:0] attn [0:H-1][0:W-1][0:3];
    logic signed [15:0] skip_gated [0:H-1][0:W-1][0:3];

    always_comb begin
        integer i,j,c;
        for (i=0;i<H;i++)
            for (j=0;j<W;j++)
                for (c=0;c<4;c++) begin
                    logic signed [17:0] sum;
                    sum = enc2[i/2][j/2][c] + enc1[i][j][c];
                    sum = sum >>> 1;

                    if (sum < -16'sd4096)
                        attn[i][j][c] = 0;
                    else if (sum > 16'sd4096)
                        attn[i][j][c] = 16'sd4096;
                    else
                        attn[i][j][c] = (sum >>> 1) + 16'sd2048;

                    skip_gated[i][j][c] = (enc1[i][j][c] * attn[i][j][c]) >>> 12;
                end
    end

    // =========================
    // Stage 5: Decoder Merge
    // =========================
    logic signed [15:0] dec [0:H-1][0:W-1][0:7];

    always_comb begin
        integer i,j,c;
        for (i=0;i<H;i++)
            for (j=0;j<W;j++)
                for (c=0;c<8;c++)
                    dec[i][j][c] = (c < 4) ? skip_gated[i][j][c]
                                           : enc2[i/2][j/2][c];
    end

    // =========================
    // Stage 6: Conv1x1 + Sigmoid
    // =========================
    always_comb begin
        integer i,j,c;
        for (i=0;i<H;i++)
            for (j=0;j<W;j++) begin
                logic signed [47:0] acc;
                acc = 0;
                for (c=0;c<8;c++)
                    acc += dec[i][j][c] * Wout[0][c];

                acc = acc >>> 12;

                if (acc < -16'sd8192)
                    mask[i][j] = 0;
                else if (acc > 16'sd8192)
                    mask[i][j] = 16'sd4096;
                else
                    mask[i][j] = (acc >>> 2) + 16'sd2048;
            end
    end

    assign valid_out = valid_in;

endmodule