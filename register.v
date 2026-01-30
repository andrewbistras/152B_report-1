`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 01/12/2026 12:28:49 PM
// Design Name: 
// Module Name: register
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module register(
    input clk,
    input rst,
    input WrEn,
    input [4:0] Ra,
    input [4:0] Rb,
    input [4:0] Rw,
    input [15:0] busW, 
    output [15:0] busA,
    output [15:0] busB 
    );
    
    reg [15:0] registers [31:0];
    
    assign busA = registers[Ra];
    assign busB = registers[Rb];
    
    always @(posedge clk) begin
        
        if (rst) begin
            registers[0] <= 16'b0;
            registers[1] <= 16'b0;
            registers[2] <= 16'b0;
            registers[3] <= 16'b0;
            registers[4] <= 16'b0;
            registers[5] <= 16'b0;
            registers[6] <= 16'b0;
            registers[7] <= 16'b0;
            registers[8] <= 16'b0;
            registers[9] <= 16'b0;
            registers[10] <= 16'b0;
            registers[11] <= 16'b0;
            registers[12] <= 16'b0;
            registers[13] <= 16'b0;
            registers[14] <= 16'b0;
            registers[15] <= 16'b0;
            registers[16] <= 16'b0;
            registers[17] <= 16'b0;
            registers[18] <= 16'b0;
            registers[19] <= 16'b0;
            registers[20] <= 16'b0;
            registers[21] <= 16'b0;
            registers[22] <= 16'b0;
            registers[23] <= 16'b0;
            registers[24] <= 16'b0;
            registers[25] <= 16'b0;
            registers[26] <= 16'b0;
            registers[27] <= 16'b0;
            registers[28] <= 16'b0;
            registers[29] <= 16'b0;
            registers[30] <= 16'b0;
            registers[31] <= 16'b0;
        end
        else if (WrEn) begin
            registers[Rw] <= busW;
        end
            
    end    
            
    
endmodule
