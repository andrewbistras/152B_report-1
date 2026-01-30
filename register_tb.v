`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 01/12/2026 01:23:04 PM
// Design Name: 
// Module Name: register_tb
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

    
    module register_tb;
    
        reg clk;
        reg rst;
        reg WrEn;
        reg [4:0] Ra;
        reg [4:0] Rb;
        reg [4:0] Rw;
        reg [15:0] busW;
        wire [15:0] busA;
        wire [15:0] busB;
        
        register register_obj (
            .clk(clk),
            .rst(rst),
            .WrEn(WrEn),
            .Ra(Ra),
            .Rb(Rb),
            .Rw(Rw),
            .busW(busW),
            .busA(busA),
            .busB(busB)
        );
        
        always #10 clk = ~clk;
        
        initial begin
            // =========================
            // Initial values
            // =========================
            clk  = 0;
            rst  = 0;
            WrEn = 0;
            Ra   = 0;
            Rb   = 0;
            Rw   = 0;
            busW = 0;
    
            // =========================
            // 1) Synchronous Reset
            // =========================
            #5;
            rst = 1;              // Assert reset
            WrEn = 1;             // Even with write enabled
            busW = 16'hFFFF;
            Rw   = 5'd5;
            #20;                  // Reset sampled on rising edge

            rst = 0;
            
            #20;
    
            // =========================
            // 2) Write to register 10
            // =========================
            WrEn = 1;
            Rw   = 5'd10;
            busW = 16'h0001;
            #20;
    
            // =========================
            // 3) Read register 10 on both ports
            // =========================
            WrEn = 0;
            Ra   = 5'd10;
            Rb   = 5'd10;
            #35;
    
            // =========================
            // 4) Concurrent Read & Write SAME register
            // Output should reflect NEW value
            // =========================
            WrEn = 1;
            Rw   = 5'd10;
            busW = 16'h00AA;
            Ra   = 5'd10;
            Rb   = 5'd10;
            #20;
    
            // =========================
            // 5) Dual read, different registers
            // =========================
            WrEn = 1;
            Rw   = 5'd3;
            busW = 16'h1234;
            #20;
    
            WrEn = 0;
            Ra   = 5'd3;
            Rb   = 5'd10;
            #20;
    
            // =========================
            // 6) Boundary registers (0 and 31)
            // =========================
            WrEn = 1;
            Rw   = 5'd0;
            busW = 16'hAAAA;
            #20;
    
            Rw   = 5'd31;
            busW = 16'h5555;
            #20;
    
            WrEn = 0;
            Ra   = 5'd0;
            Rb   = 5'd31;
            #20;
    
            // =========================
            // 7) Write disabled (should NOT change)
            // =========================
            WrEn = 0;
            Rw   = 5'd3;
            busW = 16'hFFFF;
            #20;
    
            Ra = 5'd3;  // Should still read 0x1234
            #20;
    
            // =========================
            // 8) Reset during active write
            // Reset must win
            // =========================
            WrEn = 1;
            rst  = 1;
            Rw   = 5'd8;
            busW = 16'hDEAD;
            #20;
    
            rst  = 0;
            WrEn = 0;
            Ra   = 5'd8;  // Should read 0
            #20;
    
            // =========================
            // End simulation
            // =========================
            #40;
            $stop;
        end
    endmodule
