//=============================================================================
// Testbench for 16-bit ALU
//=============================================================================
`timescale 1ns/1ps

module alu_16bit_tb;
    
    // Test signals
    reg  [15:0] A, B;
    reg  [3:0]  ALU_Ctrl;
    wire [15:0] S;
    wire        Zero, Overflow;
    
    // Instantiate ALU
    alu_16bit uut(
        .A(A),
        .B(B),
        .ALU_Ctrl(ALU_Ctrl),
        .S(S),
        .Zero(Zero),
        .Overflow(Overflow)
    );
    
    // Test counter
    integer tests_passed = 0;
    integer tests_failed = 0;
    
    // Task to check results
    task check_result;
        input [15:0] expected_s;
        input expected_zero;
        input [127:0] op_name;  // String for operation name
    begin
        if (S === expected_s && Zero === expected_zero) begin
            $display("PASS: %s | A=%h, B=%h | S=%h (exp=%h), Zero=%b",
                     op_name, A, B, S, expected_s, Zero);
            tests_passed = tests_passed + 1;
        end else begin
            $display("FAIL: %s | A=%h, B=%h | S=%h (exp=%h), Zero=%b (exp=%b)",
                     op_name, A, B, S, expected_s, Zero, expected_zero);
            tests_failed = tests_failed + 1;
        end
    end
    endtask

    // Task to check results including overflow flag
    task check_result_with_overflow;
        input [15:0] expected_s;
        input expected_zero;
        input expected_overflow;
        input [127:0] op_name;
    begin
        if (S === expected_s && Zero === expected_zero && Overflow === expected_overflow) begin
            $display("PASS: %s | A=%h, B=%h | S=%h, Zero=%b, Overflow=%b",
                     op_name, A, B, S, Zero, Overflow);
            tests_passed = tests_passed + 1;
        end else begin
            $display("FAIL: %s | A=%h, B=%h | S=%h (exp=%h), Zero=%b (exp=%b), Overflow=%b (exp=%b)",
                     op_name, A, B, S, expected_s, Zero, expected_zero, Overflow, expected_overflow);
            tests_failed = tests_failed + 1;
        end
    end
    endtask
    
    initial begin
        $display("=============================================================");
        $display("Starting 16-bit ALU Testbench");
        $display("=============================================================\n");
        
        //=====================================================================
        // Test Addition (0001)
        //=====================================================================
        $display("--- Testing Addition (ALU_Ctrl = 0001) ---");
        ALU_Ctrl = 4'b0001;
        
        A = 16'h0005; B = 16'h0003; #10;
        check_result(16'h0008, 1'b0, "ADD");
        
        A = 16'h7FFF; B = 16'h0001; #10;  // 32767 + 1 = -32768 (overflow)
        check_result_with_overflow(16'h8000, 1'b0, 1'b1, "ADD overflow");
        
        A = 16'hFFFF; B = 16'h0001; #10;  // -1 + 1 = 0
        check_result(16'h0000, 1'b1, "ADD");
        
        A = 16'h1234; B = 16'h4321; #10;
        check_result(16'h5555, 1'b0, "ADD");
        
        //=====================================================================
        // Test Subtraction (0000)
        //=====================================================================
        $display("\n--- Testing Subtraction (ALU_Ctrl = 0000) ---");
        ALU_Ctrl = 4'b0000;
        
        A = 16'h0008; B = 16'h0003; #10;
        check_result(16'h0005, 1'b0, "SUB");
        
        A = 16'h0003; B = 16'h0003; #10;
        check_result(16'h0000, 1'b1, "SUB");
        
        A = 16'h0000; B = 16'h0001; #10;  // 0 - 1 = -1 (0xFFFF)
        check_result(16'hFFFF, 1'b0, "SUB");
        
        A = 16'h8000; B = 16'h0001; #10;  // -32768 - 1 = 32767 (overflow)
        check_result_with_overflow(16'h7FFF, 1'b0, 1'b1, "SUB overflow");
        
        //=====================================================================
        // Test Bitwise OR (0010)
        //=====================================================================
        $display("\n--- Testing Bitwise OR (ALU_Ctrl = 0010) ---");
        ALU_Ctrl = 4'b0010;
        
        A = 16'hF0F0; B = 16'h0F0F; #10;
        check_result(16'hFFFF, 1'b0, "OR");
        
        A = 16'h0000; B = 16'h0000; #10;
        check_result(16'h0000, 1'b1, "OR");
        
        A = 16'hAAAA; B = 16'h5555; #10;
        check_result(16'hFFFF, 1'b0, "OR");
        
        //=====================================================================
        // Test Bitwise AND (0011)
        //=====================================================================
        $display("\n--- Testing Bitwise AND (ALU_Ctrl = 0011) ---");
        ALU_Ctrl = 4'b0011;
        
        A = 16'hF0F0; B = 16'h0F0F; #10;
        check_result(16'h0000, 1'b1, "AND");
        
        A = 16'hFFFF; B = 16'hAAAA; #10;
        check_result(16'hAAAA, 1'b0, "AND");
        
        A = 16'h1234; B = 16'hFFFF; #10;
        check_result(16'h1234, 1'b0, "AND");
        
        //=====================================================================
        // Test Decrement (0100)
        //=====================================================================
        $display("\n--- Testing Decrement (ALU_Ctrl = 0100) ---");
        ALU_Ctrl = 4'b0100;
        
        A = 16'h0005; B = 16'hXXXX; #10;  // B is don't care
        check_result(16'h0004, 1'b0, "DEC");
        
        A = 16'h0001; B = 16'h0000; #10;
        check_result(16'h0000, 1'b1, "DEC");
        
        A = 16'h0000; B = 16'h0000; #10;  // 0 - 1 = -1
        check_result(16'hFFFF, 1'b0, "DEC");

        A = 16'h8000; B = 16'h0000; #10;  // -32768 - 1 = 32767 (overflow)
        check_result_with_overflow(16'h7FFF, 1'b0, 1'b1, "DEC overflow");

        //=====================================================================
        // Test Increment (0101)
        //=====================================================================
        $display("\n--- Testing Increment (ALU_Ctrl = 0101) ---");
        ALU_Ctrl = 4'b0101;
        
        A = 16'h0005; B = 16'hXXXX; #10;
        check_result(16'h0006, 1'b0, "INC");
        
        A = 16'hFFFF; B = 16'h0000; #10;  // -1 + 1 = 0
        check_result(16'h0000, 1'b1, "INC");
        
        A = 16'h00FF; B = 16'h0000; #10;
        check_result(16'h0100, 1'b0, "INC");

        A = 16'h7FFF; B = 16'h0000; #10;  // 32767 + 1 = -32768 (overflow)
        check_result_with_overflow(16'h8000, 1'b0, 1'b1, "INC overflow");

        //=====================================================================
        // Test Invert/Negate (0110)
        //=====================================================================
        $display("\n--- Testing Invert/Negate (ALU_Ctrl = 0110) ---");
        ALU_Ctrl = 4'b0110;
        
        A = 16'h0005; B = 16'hXXXX; #10;  // -5 = 0xFFFB
        check_result(16'hFFFB, 1'b0, "INV");
        
        A = 16'hFFFF; B = 16'h0000; #10;  // -(-1) = 1
        check_result(16'h0001, 1'b0, "INV");
        
        A = 16'h0000; B = 16'h0000; #10;  // -0 = 0
        check_result(16'h0000, 1'b1, "INV");
        
        A = 16'h0001; B = 16'h0000; #10;  // -1 = 0xFFFF
        check_result(16'hFFFF, 1'b0, "INV");

        A = 16'h8000; B = 16'h0000; #10;  // -(-32768) = -32768 (overflow, can't represent +32768)
        check_result_with_overflow(16'h8000, 1'b0, 1'b1, "INV overflow");

        //=====================================================================
        // Test Logical Shift Left (1000)
        //=====================================================================
        $display("\n--- Testing Logical Shift Left (ALU_Ctrl = 1000) ---");
        ALU_Ctrl = 4'b1000;
        
        A = 16'h0001; B = 16'h0004; #10;  // 1 << 4 = 16
        check_result(16'h0010, 1'b0, "LSL");
        
        A = 16'h00FF; B = 16'h0008; #10;  // 0xFF << 8 = 0xFF00
        check_result(16'hFF00, 1'b0, "LSL");
        
        A = 16'h8001; B = 16'h0001; #10;  // Shift by 1
        check_result(16'h0002, 1'b0, "LSL");
        
        A = 16'hFFFF; B = 16'h0000; #10;  // Shift by 0
        check_result(16'hFFFF, 1'b0, "LSL");

        A = 16'h8000; B = 16'h0001; #10;  // 0x8000 << 1 = 0x0000 (bit shifts out)
        check_result(16'h0000, 1'b1, "LSL zero");

        //=====================================================================
        // Test Logical Shift Right (1010)
        //=====================================================================
        $display("\n--- Testing Logical Shift Right (ALU_Ctrl = 1010) ---");
        ALU_Ctrl = 4'b1010;
        
        A = 16'h0010; B = 16'h0004; #10;  // 16 >> 4 = 1
        check_result(16'h0001, 1'b0, "LSR");
        
        A = 16'hFF00; B = 16'h0008; #10;  // 0xFF00 >> 8 = 0x00FF
        check_result(16'h00FF, 1'b0, "LSR");
        
        A = 16'h8000; B = 16'h0001; #10;  // MSB shifted, fills with 0
        check_result(16'h4000, 1'b0, "LSR");
        
        A = 16'hFFFF; B = 16'h000F; #10;  // Shift by 15
        check_result(16'h0001, 1'b0, "LSR");

        A = 16'h0001; B = 16'h0001; #10;  // 1 >> 1 = 0
        check_result(16'h0000, 1'b1, "LSR zero");

        //=====================================================================
        // Test Arithmetic Shift Left (1100)
        //=====================================================================
        $display("\n--- Testing Arithmetic Shift Left (ALU_Ctrl = 1100) ---");
        ALU_Ctrl = 4'b1100;
        
        A = 16'h0001; B = 16'h0004; #10;
        check_result(16'h0010, 1'b0, "ASL");
        $display("INFO: Overflow=%b (expected 0 - no sign change)", Overflow);
        
        A = 16'h4000; B = 16'h0001; #10;  // Sign changes: overflow!
        check_result(16'h8000, 1'b0, "ASL");
        $display("INFO: Overflow=%b (expected 1 - sign changed)", Overflow);
        
        A = 16'hC000; B = 16'h0001; #10;  // Negative stays negative
        check_result(16'h8000, 1'b0, "ASL");
        $display("INFO: Overflow=%b (expected 0 - sign preserved)", Overflow);

        A = 16'h8000; B = 16'h0001; #10;  // 0x8000 << 1 = 0x0000, sign changed (overflow)
        check_result_with_overflow(16'h0000, 1'b1, 1'b1, "ASL zero+overflow");

        //=====================================================================
        // Test Arithmetic Shift Right (1110)
        //=====================================================================
        $display("\n--- Testing Arithmetic Shift Right (ALU_Ctrl = 1110) ---");
        ALU_Ctrl = 4'b1110;
        
        A = 16'h0010; B = 16'h0004; #10;  // Positive: same as LSR
        check_result(16'h0001, 1'b0, "ASR");
        
        A = 16'h8000; B = 16'h0001; #10;  // Negative: sign-extended
        check_result(16'hC000, 1'b0, "ASR");
        
        A = 16'hFFF0; B = 16'h0004; #10;  // -16 >> 4 = -1
        check_result(16'hFFFF, 1'b0, "ASR");
        
        A = 16'h8000; B = 16'h000F; #10;  // Shift by 15
        check_result(16'hFFFF, 1'b0, "ASR");

        A = 16'h0001; B = 16'h0001; #10;  // 1 >> 1 = 0 (positive number, no sign extension needed)
        check_result(16'h0000, 1'b1, "ASR zero");

        //=====================================================================
        // Test Set on Less than or Equal (1001)
        //=====================================================================
        $display("\n--- Testing Set on Less than or Equal (ALU_Ctrl = 1001) ---");
        ALU_Ctrl = 4'b1001;
        
        A = 16'h0003; B = 16'h0005; #10;  // 3 <= 5: true
        check_result(16'h0001, 1'b0, "SLE");
        
        A = 16'h0005; B = 16'h0005; #10;  // 5 <= 5: true
        check_result(16'h0001, 1'b0, "SLE");
        
        A = 16'h0007; B = 16'h0005; #10;  // 7 <= 5: false
        check_result(16'h0000, 1'b1, "SLE");
        
        A = 16'hFFFF; B = 16'h0001; #10;  // -1 <= 1: true
        check_result(16'h0001, 1'b0, "SLE");
        
        A = 16'h0001; B = 16'hFFFF; #10;  // 1 <= -1: false
        check_result(16'h0000, 1'b1, "SLE");
        
        A = 16'h8000; B = 16'h7FFF; #10;  // -32768 <= 32767: true
        check_result(16'h0001, 1'b0, "SLE");
        
        A = 16'hFFFF; B = 16'hFFFF; #10;  // -1 <= -1: true
        check_result(16'h0001, 1'b0, "SLE");
        
        //=====================================================================
        // Summary
        //=====================================================================
        $display("\n=============================================================");
        $display("Test Summary: %0d PASSED, %0d FAILED", tests_passed, tests_failed);
        $display("=============================================================");
        
        $finish;
    end
    
endmodule
