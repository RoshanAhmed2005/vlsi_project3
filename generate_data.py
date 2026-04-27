# Save as generate_data.py
def generate_tester_data(input_file, output_file, num_channels=6, num_chains=64):
    with open(input_file, 'r') as f_in, open(output_file, 'w') as f_out:
        line_num = 0
        for line in f_in:
            line = line.strip()
            if not line or line.startswith("//"):
                continue
            line_num += 1
            
            # Initialize tester slice with 0s (default for 'e' bits)
            tester_slice = ['0'] * num_channels
            
            # Map care-bits from the 64-bit scan slice to the 6-bit tester slice
            for i in range(num_chains):
                if line[i] in ('0', '1'):
                    # BIT ORDER FIX: 
                    # Verilog tester_chan[m] is the (num_channels - 1 - m)-th char in the file
                    channel_idx = i % num_channels
                    file_char_pos = (num_channels - 1) - channel_idx
                    
                    # Conflict Check
                    if tester_slice[file_char_pos] != '0' and tester_slice[file_char_pos] != line[i]:
                        print(f"CONFLICT: Slice {line_num}, Channel {channel_idx} needs both 0 and 1!")
                    
                    tester_slice[file_char_pos] = line[i]
            
            f_out.write("".join(tester_slice) + "\n")

if __name__ == "__main__":
    generate_tester_data("testcubes.txt", "testerdata.txt")
    print("Generated testerdata.txt with correct bit-ordering.")