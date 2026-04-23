`define NUM_CHAINS 64
`define SCAN_LEN   200
`define NUM_VECTORS  30
`define TEST_CUBE_FILE   "testcubes.txt"

`define TESTER_DATA_FILE   "testerdata.txt"

// Set this based on number of channels your decompressor needs
`define NUM_TESTER_CHANNELS  64  

// {scanmode, shift in any clock cycle does the following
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


// Put your code here, tempcode below can be deleted

   // begin tempcode
   integer       i,j;

   initial scanmode = 1;
     
   always @(posedge clk) begin
      if (start_test) begin
	 for (i = 0; i < `NUM_VECTORS; i=i+1) begin
	    // shift in scan slices
	    for (j = 0; j < `SCAN_LEN; j=j+1) begin
	       #1 scanmode = 1;
	       shift = 1;
	       sdi = tester_chan;
	       @(posedge clk);
	    end
	    // capture cycle
	    #1 scanmode = 0;
	    @(posedge clk);
	 end
      end
   end
   // end tempcode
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
