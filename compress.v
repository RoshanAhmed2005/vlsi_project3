// Decompressor Design:
// Uses a 15-channel XOR broadcast network to drive 64 scan chains.
// The mixing matrix is derived from a 15-bit LFSR (poly: x^15 + x^11 + x^6 + x^2 + 1).
// Each sdi[i] is a fixed XOR combination of tester channel bits.
// No internal storage needed - the XOR connections are purely combinational.
// The controller shifts 200 slices per test vector, then issues a capture cycle.
// Compression ratio: 64/15 = 4.27x

`define NUM_CHAINS 64
`define SCAN_LEN   200
`define NUM_VECTORS  30
`define TEST_CUBE_FILE   "testcubes.txt"

`define TESTER_DATA_FILE   "testerdata.txt"

// 15 tester channels for ~4.3x compression
`define NUM_TESTER_CHANNELS  15

// {scanmode, shift} in any clock cycle does the following
// {1,1} - tester slice read from file and scan chains shifted
// {1,0} - tester slice read from file, but no scan shifting
// {0,X} - capture cycle, no tester data read and no scan shifting


module decompressor(clk,rst,start_test,tester_chan,scanmode,shift,sdi);
   input         clk;
   input 	 rst;
   input 	 start_test;
   input [`NUM_TESTER_CHANNELS-1:0] tester_chan;
   output reg       scanmode;
   output reg 	 shift;
   output reg [`NUM_CHAINS-1:0] sdi;

   // XOR broadcast network (purely combinational)
   // Mixing matrix rows from 15-bit LFSR: x^15 + x^11 + x^6 + x^2 + 1
   wire [63:0] decomp_out;
   assign decomp_out[0] = tester_chan[0];
   assign decomp_out[1] = tester_chan[1];
   assign decomp_out[2] = tester_chan[0] ^ tester_chan[2];
   assign decomp_out[3] = tester_chan[1] ^ tester_chan[3];
   assign decomp_out[4] = tester_chan[0] ^ tester_chan[2] ^ tester_chan[4];
   assign decomp_out[5] = tester_chan[1] ^ tester_chan[3] ^ tester_chan[5];
   assign decomp_out[6] = tester_chan[2] ^ tester_chan[4] ^ tester_chan[6];
   assign decomp_out[7] = tester_chan[3] ^ tester_chan[5] ^ tester_chan[7];
   assign decomp_out[8] = tester_chan[0] ^ tester_chan[4] ^ tester_chan[6] ^ tester_chan[8];
   assign decomp_out[9] = tester_chan[1] ^ tester_chan[5] ^ tester_chan[7] ^ tester_chan[9];
   assign decomp_out[10] = tester_chan[2] ^ tester_chan[6] ^ tester_chan[8] ^ tester_chan[10];
   assign decomp_out[11] = tester_chan[0] ^ tester_chan[3] ^ tester_chan[7] ^ tester_chan[9] ^ tester_chan[11];
   assign decomp_out[12] = tester_chan[1] ^ tester_chan[4] ^ tester_chan[8] ^ tester_chan[10] ^ tester_chan[12];
   assign decomp_out[13] = tester_chan[2] ^ tester_chan[5] ^ tester_chan[9] ^ tester_chan[11] ^ tester_chan[13];
   assign decomp_out[14] = tester_chan[0] ^ tester_chan[3] ^ tester_chan[6] ^ tester_chan[10] ^ tester_chan[12] ^ tester_chan[14];
   assign decomp_out[15] = tester_chan[1] ^ tester_chan[4] ^ tester_chan[7] ^ tester_chan[11] ^ tester_chan[13];
   assign decomp_out[16] = tester_chan[0] ^ tester_chan[2] ^ tester_chan[5] ^ tester_chan[8] ^ tester_chan[12] ^ tester_chan[14];
   assign decomp_out[17] = tester_chan[1] ^ tester_chan[3] ^ tester_chan[6] ^ tester_chan[9] ^ tester_chan[13];
   assign decomp_out[18] = tester_chan[0] ^ tester_chan[2] ^ tester_chan[4] ^ tester_chan[7] ^ tester_chan[10] ^ tester_chan[14];
   assign decomp_out[19] = tester_chan[1] ^ tester_chan[3] ^ tester_chan[5] ^ tester_chan[8] ^ tester_chan[11];
   assign decomp_out[20] = tester_chan[2] ^ tester_chan[4] ^ tester_chan[6] ^ tester_chan[9] ^ tester_chan[12];
   assign decomp_out[21] = tester_chan[3] ^ tester_chan[5] ^ tester_chan[7] ^ tester_chan[10] ^ tester_chan[13];
   assign decomp_out[22] = tester_chan[4] ^ tester_chan[6] ^ tester_chan[8] ^ tester_chan[11] ^ tester_chan[14];
   assign decomp_out[23] = tester_chan[0] ^ tester_chan[5] ^ tester_chan[7] ^ tester_chan[9] ^ tester_chan[12];
   assign decomp_out[24] = tester_chan[0] ^ tester_chan[1] ^ tester_chan[6] ^ tester_chan[8] ^ tester_chan[10] ^ tester_chan[13];
   assign decomp_out[25] = tester_chan[1] ^ tester_chan[2] ^ tester_chan[7] ^ tester_chan[9] ^ tester_chan[11] ^ tester_chan[14];
   assign decomp_out[26] = tester_chan[2] ^ tester_chan[3] ^ tester_chan[8] ^ tester_chan[10] ^ tester_chan[12];
   assign decomp_out[27] = tester_chan[0] ^ tester_chan[3] ^ tester_chan[4] ^ tester_chan[9] ^ tester_chan[11] ^ tester_chan[13];
   assign decomp_out[28] = tester_chan[1] ^ tester_chan[4] ^ tester_chan[5] ^ tester_chan[10] ^ tester_chan[12] ^ tester_chan[14];
   assign decomp_out[29] = tester_chan[2] ^ tester_chan[5] ^ tester_chan[6] ^ tester_chan[11] ^ tester_chan[13];
   assign decomp_out[30] = tester_chan[0] ^ tester_chan[3] ^ tester_chan[6] ^ tester_chan[7] ^ tester_chan[12] ^ tester_chan[14];
   assign decomp_out[31] = tester_chan[0] ^ tester_chan[1] ^ tester_chan[4] ^ tester_chan[7] ^ tester_chan[8] ^ tester_chan[13];
   assign decomp_out[32] = tester_chan[0] ^ tester_chan[1] ^ tester_chan[2] ^ tester_chan[5] ^ tester_chan[8] ^ tester_chan[9] ^ tester_chan[14];
   assign decomp_out[33] = tester_chan[0] ^ tester_chan[1] ^ tester_chan[2] ^ tester_chan[3] ^ tester_chan[6] ^ tester_chan[9] ^ tester_chan[10];
   assign decomp_out[34] = tester_chan[1] ^ tester_chan[2] ^ tester_chan[3] ^ tester_chan[4] ^ tester_chan[7] ^ tester_chan[10] ^ tester_chan[11];
   assign decomp_out[35] = tester_chan[2] ^ tester_chan[3] ^ tester_chan[4] ^ tester_chan[5] ^ tester_chan[8] ^ tester_chan[11] ^ tester_chan[12];
   assign decomp_out[36] = tester_chan[0] ^ tester_chan[3] ^ tester_chan[4] ^ tester_chan[5] ^ tester_chan[6] ^ tester_chan[9] ^ tester_chan[12] ^ tester_chan[13];
   assign decomp_out[37] = tester_chan[0] ^ tester_chan[1] ^ tester_chan[4] ^ tester_chan[5] ^ tester_chan[6] ^ tester_chan[7] ^ tester_chan[10] ^ tester_chan[13] ^ tester_chan[14];
   assign decomp_out[38] = tester_chan[1] ^ tester_chan[2] ^ tester_chan[5] ^ tester_chan[6] ^ tester_chan[7] ^ tester_chan[8] ^ tester_chan[11] ^ tester_chan[14];
   assign decomp_out[39] = tester_chan[0] ^ tester_chan[2] ^ tester_chan[3] ^ tester_chan[6] ^ tester_chan[7] ^ tester_chan[8] ^ tester_chan[9] ^ tester_chan[12];
   assign decomp_out[40] = tester_chan[1] ^ tester_chan[3] ^ tester_chan[4] ^ tester_chan[7] ^ tester_chan[8] ^ tester_chan[9] ^ tester_chan[10] ^ tester_chan[13];
   assign decomp_out[41] = tester_chan[2] ^ tester_chan[4] ^ tester_chan[5] ^ tester_chan[8] ^ tester_chan[9] ^ tester_chan[10] ^ tester_chan[11] ^ tester_chan[14];
   assign decomp_out[42] = tester_chan[0] ^ tester_chan[3] ^ tester_chan[5] ^ tester_chan[6] ^ tester_chan[9] ^ tester_chan[10] ^ tester_chan[11] ^ tester_chan[12];
   assign decomp_out[43] = tester_chan[1] ^ tester_chan[4] ^ tester_chan[6] ^ tester_chan[7] ^ tester_chan[10] ^ tester_chan[11] ^ tester_chan[12] ^ tester_chan[13];
   assign decomp_out[44] = tester_chan[2] ^ tester_chan[5] ^ tester_chan[7] ^ tester_chan[8] ^ tester_chan[11] ^ tester_chan[12] ^ tester_chan[13] ^ tester_chan[14];
   assign decomp_out[45] = tester_chan[3] ^ tester_chan[6] ^ tester_chan[8] ^ tester_chan[9] ^ tester_chan[12] ^ tester_chan[13] ^ tester_chan[14];
   assign decomp_out[46] = tester_chan[0] ^ tester_chan[4] ^ tester_chan[7] ^ tester_chan[9] ^ tester_chan[10] ^ tester_chan[13] ^ tester_chan[14];
   assign decomp_out[47] = tester_chan[1] ^ tester_chan[5] ^ tester_chan[8] ^ tester_chan[10] ^ tester_chan[11] ^ tester_chan[14];
   assign decomp_out[48] = tester_chan[2] ^ tester_chan[6] ^ tester_chan[9] ^ tester_chan[11] ^ tester_chan[12];
   assign decomp_out[49] = tester_chan[3] ^ tester_chan[7] ^ tester_chan[10] ^ tester_chan[12] ^ tester_chan[13];
   assign decomp_out[50] = tester_chan[0] ^ tester_chan[4] ^ tester_chan[8] ^ tester_chan[11] ^ tester_chan[13] ^ tester_chan[14];
   assign decomp_out[51] = tester_chan[0] ^ tester_chan[1] ^ tester_chan[5] ^ tester_chan[9] ^ tester_chan[12] ^ tester_chan[14];
   assign decomp_out[52] = tester_chan[0] ^ tester_chan[1] ^ tester_chan[2] ^ tester_chan[6] ^ tester_chan[10] ^ tester_chan[13];
   assign decomp_out[53] = tester_chan[1] ^ tester_chan[2] ^ tester_chan[3] ^ tester_chan[7] ^ tester_chan[11] ^ tester_chan[14];
   assign decomp_out[54] = tester_chan[2] ^ tester_chan[3] ^ tester_chan[4] ^ tester_chan[8] ^ tester_chan[12];
   assign decomp_out[55] = tester_chan[3] ^ tester_chan[4] ^ tester_chan[5] ^ tester_chan[9] ^ tester_chan[13];
   assign decomp_out[56] = tester_chan[0] ^ tester_chan[4] ^ tester_chan[5] ^ tester_chan[6] ^ tester_chan[10] ^ tester_chan[14];
   assign decomp_out[57] = tester_chan[0] ^ tester_chan[1] ^ tester_chan[5] ^ tester_chan[6] ^ tester_chan[7] ^ tester_chan[11];
   assign decomp_out[58] = tester_chan[1] ^ tester_chan[2] ^ tester_chan[6] ^ tester_chan[7] ^ tester_chan[8] ^ tester_chan[12];
   assign decomp_out[59] = tester_chan[0] ^ tester_chan[2] ^ tester_chan[3] ^ tester_chan[7] ^ tester_chan[8] ^ tester_chan[9] ^ tester_chan[13];
   assign decomp_out[60] = tester_chan[1] ^ tester_chan[3] ^ tester_chan[4] ^ tester_chan[8] ^ tester_chan[9] ^ tester_chan[10] ^ tester_chan[14];
   assign decomp_out[61] = tester_chan[0] ^ tester_chan[2] ^ tester_chan[4] ^ tester_chan[5] ^ tester_chan[9] ^ tester_chan[10] ^ tester_chan[11];
   assign decomp_out[62] = tester_chan[1] ^ tester_chan[3] ^ tester_chan[5] ^ tester_chan[6] ^ tester_chan[10] ^ tester_chan[11] ^ tester_chan[12];
   assign decomp_out[63] = tester_chan[0] ^ tester_chan[2] ^ tester_chan[4] ^ tester_chan[6] ^ tester_chan[7] ^ tester_chan[11] ^ tester_chan[12] ^ tester_chan[13];

   // Controller - uses same procedural style as original tempcode
   integer i, j;

   initial scanmode = 1;

   always @(posedge clk) begin
      if (start_test) begin
         for (i = 0; i < `NUM_VECTORS; i=i+1) begin
            // shift in 200 scan slices
            for (j = 0; j < `SCAN_LEN; j=j+1) begin
               #1 scanmode = 1;
               shift = 1;
               sdi = decomp_out;
               @(posedge clk);
            end
            // capture cycle
            #1 scanmode = 0;
            @(posedge clk);
         end
      end
   end

endmodule



module chip(clk,rst,start_test);
   input         clk;
   input 	 rst;
   input         start_test;
 
   wire 	 scanmode;
   wire          shift;
   wire [`NUM_CHAINS-1:0] 	sdi;
   wire [`NUM_CHAINS-1:0] 	sdo;
   integer 			fd;
   reg [`NUM_TESTER_CHANNELS-1:0] tester_chan;
   reg [`NUM_TESTER_CHANNELS-1:0] tester_slice;

 		

   scanchains circuit(clk,scanmode,shift,sdi,sdo);
   decompressor compress(clk,rst,start_test,tester_chan,scanmode,
				 shift,sdi);


   // Read Data from TESTER_DATA_FILE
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

   integer 	 num;
   integer 	 flag;
   reg [2047:0]  str;

      
   begin
      flag = 0;
      while ( !flag ) begin
         flag = $fscanf(file_desc,"%b",tester_slice);
         if ( flag == 0 ) begin
            // Skip comments
            num = $fgets(str, file_desc);
         end
      end
   end
endtask
  
endmodule