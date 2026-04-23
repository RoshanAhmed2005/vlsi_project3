module testbench;

   reg clk,rst,start_test;
   parameter cycle = 10;
   integer fd;
   integer i,j,k;
   integer num_tester_slices,num_captures;
   reg [`NUM_CHAINS*4-1:0] hex_str;
   reg [`NUM_CHAINS-1:0] scan_slice;
   reg 			 match;
   
      
   // instantiate chip here
   chip testchip (clk,rst,start_test);
   
   //clock generator   	
   always #(cycle / 2) clk = ~clk; 

   //Open file
   initial begin
      fd = $fopen(`TEST_CUBE_FILE,"r");
      if (fd == 0) begin
	 $display("Error opening Test Cube File:  %s",`TEST_CUBE_FILE);
	 $finish;
      end
   end

   initial begin
      $display("Starting Test");
      num_tester_slices = 0;
      num_captures = 0;
      clk = 0;
      start_test=0;
      @(negedge clk) begin
	 rst = 1;
	 start_test = 1;
      end
      @(posedge clk)
	#1 rst = 0;
   end 

   always @(posedge clk) begin
      // Count tester slices
      if ( testchip.circuit.scanmode && start_test )
	 num_tester_slices = num_tester_slices + 1;
      // Check for capture cycle
        if ( !testchip.circuit.scanmode && start_test ) begin
	 // Check that scan chain values match testcube
	 num_captures = num_captures+1;
	 for (j = 0; j < `SCAN_LEN; j=j+1) begin
	    $display("Test Cube %2d, Scan Slice %2d",num_captures,j+1);
	    read_testcube(fd);
	    $write("%h\n",hex_str);
	    for (k = `NUM_CHAINS-1; k > -1; k=k-1) begin
	       scan_slice[k] = testchip.circuit.chain[k][j];
	       $write("%d",scan_slice[k]);
	    end
	    $write("\n");
	    is_match();
	    if ( match ) begin
	       $display("Matches");
	    end     
	    else begin
	       $display("--- DOESN'T MATCH ---");
	       $finish;
	    end
	    $write("\n");
	 end
      end // if ( !testchip.circuit.scanmode && start_test )
      if ( num_captures == `NUM_VECTORS) begin
	 $display("\n\nAll Test Cubes Successfully Generated");
	 i = `NUM_TESTER_CHANNELS * (num_tester_slices-1);
	 j = `NUM_CHAINS * `SCAN_LEN * num_captures;
	 $display("\nNumber of Bits of Test Vector Data = %d\n",j);
	 $display("Number of Bits of Data on Tester = %d\n",i);
	 k = j*10/i;
	 $display("Compression ratio = %3d.%1d\n\n",k/10,k%10);
	 $finish;
      end
   end

      
task is_match;

   integer m;
   reg [3:0] c;
   reg 	     upper,lower;
   

   begin
      match = 1;
      for (m = 0; m < `NUM_CHAINS; m=m+1) begin
	 c = hex_str[4*(m+1)-1 -: 4];
	 if ( (c == 0) && (scan_slice[m] != 0) )
	   match = 0;
	 if ( (c == 1) && (scan_slice[m] != 1) )
	   match = 0;
      end
   end
endtask

		  
task read_testcube;
   input integer file_desc;

   integer num;
   integer flag;
   reg [2047:0] str;
   
   begin
      flag = 0;
      while ( !flag ) begin
	 flag = $fscanf(file_desc,"%h",hex_str);
	 if ( flag == -1 ) begin
	   // End of file
//	   $display ("ERROR:  %s file does not contain enough test cubes",
//		     `TEST_CUBE_FILE);
//	   $finish;
	 end
	 if ( flag == 0 ) begin
	   // Skip comments
	    num = $fgets(str,file_desc);
	 end
      end
//      $display("string = %h",hex_str);
   end
endtask

endmodule
