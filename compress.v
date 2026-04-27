// Decompressor Design:
// 12 tester channels + 64-bit free-running LFSR = 5.33x compression
//
// The mixing matrix (64 rows x 12 cols) is generated at init by running
// a 12-bit LFSR (poly x^12+x^6+x^4+x+1, seed=1) for 64 steps.
// Each step produces one row — no hardcoded assigns needed.
//
// sdi[i] = bias_LFSR[i] XOR (XOR of tester_chan[j] where matrix[i][j]=1)
//
// The bias LFSR shifts every cycle, randomizing the RHS so the solver
// can find solutions even when the mixing matrix is rank-deficient.
//
// Storage: 64-bit bias LFSR (within 128-bit limit)
// Compression ratio: 64/12 = 5.33x

`define NUM_CHAINS 64
`define SCAN_LEN   200
`define NUM_VECTORS  30
`define TEST_CUBE_FILE   "testcubes.txt"
`define TESTER_DATA_FILE   "testerdata.txt"
`define NUM_TESTER_CHANNELS  12

module decompressor(clk,rst,start_test,tester_chan,scanmode,shift,sdi);
   input         clk;
   input         rst;
   input         start_test;
   input [`NUM_TESTER_CHANNELS-1:0] tester_chan;
   output reg       scanmode;
   output reg       shift;
   output reg [`NUM_CHAINS-1:0] sdi;

   // Mixing matrix: generated from 12-bit LFSR at init
   reg [`NUM_TESTER_CHANNELS-1:0] mix_matrix [0:`NUM_CHAINS-1];

   // 64-bit bias LFSR: polynomial x^64 + x^4 + x^3 + x + 1
   reg [63:0] lfsr;
   wire lfsr_fb = lfsr[63] ^ lfsr[3] ^ lfsr[2] ^ lfsr[0];

   // Broadcast network: computed from matrix using loops
   reg [`NUM_CHAINS-1:0] decomp_net;
   integer ci, cj;
   always @(*) begin
      for (ci = 0; ci < `NUM_CHAINS; ci = ci + 1) begin
         decomp_net[ci] = 1'b0;
         for (cj = 0; cj < `NUM_TESTER_CHANNELS; cj = cj + 1) begin
            if (mix_matrix[ci][cj])
               decomp_net[ci] = decomp_net[ci] ^ tester_chan[cj];
         end
      end
   end

   // Final output: bias LFSR XOR broadcast network
   wire [`NUM_CHAINS-1:0] decomp_out = lfsr ^ decomp_net;

   // Build the mixing matrix from a 12-bit LFSR
   // Polynomial: x^12 + x^6 + x^4 + x + 1 (taps at bits 11, 5, 3, 0)
   // Seed: 1
   task build_matrix;
      reg [11:0] gen;
      reg        fb;
      integer    mi;
      begin
         gen = 12'd1;
         for (mi = 0; mi < `NUM_CHAINS; mi = mi + 1) begin
            mix_matrix[mi] = gen;
            fb = gen[11] ^ gen[5] ^ gen[3] ^ gen[0];
            gen = {gen[10:0], fb};
         end
      end
   endtask

   // Controller
   integer i, j;
   initial scanmode = 1;

   always @(posedge clk) begin
      if (start_test) begin
         build_matrix;
         lfsr = 64'h0000000000000140;  // bias LFSR seed = 320
         for (i = 0; i < `NUM_VECTORS; i = i + 1) begin
            for (j = 0; j < `SCAN_LEN; j = j + 1) begin
               #1 scanmode = 1;
               shift = 1;
               sdi = decomp_out;
               lfsr = {lfsr[62:0], lfsr_fb};
               @(posedge clk);
            end
            #1 scanmode = 0;
            @(posedge clk);
         end
      end
   end

endmodule



module chip(clk,rst,start_test);
   input         clk;
   input         rst;
   input         start_test;

   wire          scanmode;
   wire          shift;
   wire [`NUM_CHAINS-1:0]    sdi;
   wire [`NUM_CHAINS-1:0]    sdo;
   integer                   fd;
   reg [`NUM_TESTER_CHANNELS-1:0] tester_chan;
   reg [`NUM_TESTER_CHANNELS-1:0] tester_slice;

   scanchains circuit(clk,scanmode,shift,sdi,sdo);
   decompressor compress(clk,rst,start_test,tester_chan,scanmode,
                         shift,sdi);

   initial begin
      fd = $fopen(`TESTER_DATA_FILE,"r");
      if (fd == 0) begin
         $display("Error opening Test Cube File:  %s",`TEST_CUBE_FILE);
         $finish;
      end
   end

   always @(negedge clk) begin
      if (start_test && scanmode) begin
         read_tester(fd);
         tester_chan = tester_slice;
      end
   end

task read_tester;
   input integer file_desc;
   integer       num;
   integer       flag;
   reg [2047:0]  str;
   begin
      flag = 0;
      while ( !flag ) begin
         flag = $fscanf(file_desc,"%b",tester_slice);
         if ( flag == 0 ) begin
            num = $fgets(str, file_desc);
         end
      end
   end
endtask

endmodule