module scanchains(clk,scanmode,shift,sdi,sdo);

   input clk, scanmode, shift;
   input [`NUM_CHAINS-1:0] sdi;
   output [`NUM_CHAINS-1:0] sdo;

   reg [`NUM_CHAINS-1:0] sdo;
   reg [`SCAN_LEN-1:0]  chain[0:`NUM_CHAINS-1];
   integer 		i;
   
   
   always @(posedge clk)
     begin
	if (scanmode && shift) begin
	   for(i = 0; i < `NUM_CHAINS; i=i+1) begin
	      sdo[i] = chain[i][0];
	      chain[i] = {sdi[i],chain[i][`SCAN_LEN-1:1]};
	    end
	end
     end
endmodule
