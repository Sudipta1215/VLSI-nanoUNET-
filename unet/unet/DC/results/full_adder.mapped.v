/////////////////////////////////////////////////////////////
// Created by: Synopsys DC Ultra(TM) in wire load mode
// Version   : W-2024.09-SP1
// Date      : Wed Jan 21 16:28:34 2026
/////////////////////////////////////////////////////////////


module full_adder ( A, B, C_in, C_out, Clock, SUM );
  input [3:0] A;
  input [3:0] B;
  output [3:0] SUM;
  input C_in, Clock;
  output C_out;
  wire   c_in, n2, n3, n35, n36, n37, n38, n39, n40, n41, n42, n43, n44, n45,
         n46, n47, n48, n49;
  wire   [3:0] reg1;
  wire   [3:0] reg2;
  wire   [3:0] sum_i;

  DFF_X1 \reg1_reg[3]  ( .D(A[3]), .CK(Clock), .Q(reg1[3]), .QN(n48) );
  DFF_X1 \reg1_reg[2]  ( .D(A[2]), .CK(Clock), .Q(reg1[2]) );
  DFF_X1 \reg1_reg[1]  ( .D(A[1]), .CK(Clock), .Q(reg1[1]), .QN(n45) );
  DFF_X1 \reg1_reg[0]  ( .D(A[0]), .CK(Clock), .Q(n49), .QN(n3) );
  DFF_X1 \reg2_reg[3]  ( .D(B[3]), .CK(Clock), .Q(reg2[3]), .QN(n46) );
  DFF_X1 \reg2_reg[2]  ( .D(B[2]), .CK(Clock), .Q(reg2[2]) );
  DFF_X1 \reg2_reg[1]  ( .D(B[1]), .CK(Clock), .Q(reg2[1]), .QN(n47) );
  DFF_X1 \reg2_reg[0]  ( .D(B[0]), .CK(Clock), .QN(n2) );
  DFF_X1 c_in_reg ( .D(C_in), .CK(Clock), .Q(c_in), .QN(n44) );
  DFF_X1 \SUM_reg[3]  ( .D(sum_i[3]), .CK(Clock), .Q(SUM[3]) );
  DFF_X1 \SUM_reg[2]  ( .D(sum_i[2]), .CK(Clock), .Q(SUM[2]) );
  DFF_X1 \SUM_reg[1]  ( .D(sum_i[1]), .CK(Clock), .Q(SUM[1]) );
  DFF_X1 \SUM_reg[0]  ( .D(sum_i[0]), .CK(Clock), .Q(SUM[0]) );
  DFF_X1 C_out_reg ( .D(n35), .CK(Clock), .Q(C_out) );
  AOI22_X1 U26 ( .A1(c_in), .A2(n49), .B1(n3), .B2(n44), .ZN(n36) );
  XNOR2_X1 U27 ( .A(n2), .B(n36), .ZN(sum_i[0]) );
  AOI222_X1 U28 ( .A1(n2), .A2(n3), .B1(n2), .B2(n44), .C1(n3), .C2(n44), .ZN(
        n38) );
  AOI22_X1 U29 ( .A1(reg2[1]), .A2(n45), .B1(reg1[1]), .B2(n47), .ZN(n37) );
  XNOR2_X1 U30 ( .A(n38), .B(n37), .ZN(sum_i[1]) );
  AOI21_X1 U31 ( .B1(reg2[1]), .B2(reg1[1]), .A(n38), .ZN(n39) );
  AOI21_X1 U32 ( .B1(n47), .B2(n45), .A(n39), .ZN(n41) );
  XNOR2_X1 U33 ( .A(reg1[2]), .B(reg2[2]), .ZN(n40) );
  XNOR2_X1 U34 ( .A(n41), .B(n40), .ZN(sum_i[2]) );
  AOI22_X1 U35 ( .A1(reg2[3]), .A2(reg1[3]), .B1(n48), .B2(n46), .ZN(n42) );
  AOI222_X1 U36 ( .A1(reg1[2]), .A2(reg2[2]), .B1(reg1[2]), .B2(n41), .C1(
        reg2[2]), .C2(n41), .ZN(n43) );
  XNOR2_X1 U37 ( .A(n42), .B(n43), .ZN(sum_i[3]) );
  AOI222_X1 U38 ( .A1(n46), .A2(n48), .B1(n46), .B2(n43), .C1(n48), .C2(n43), 
        .ZN(n35) );
endmodule

