# ===========================================================================
# Lab 2 — HLS pragma sweep (runs in Vitis HLS 2024.1)
#
# Usage: Open Vitis HLS, TCL console:
#   cd C:/es3f1-labs/lab2
#   source run_lab2_sweep.tcl
# ===========================================================================

set script_dir [file normalize [file dirname [info script]]]
set output_dir "$script_dir/results"
file mkdir $output_dir

set csv_file "$output_dir/lab2_synthesis_results.csv"
set csv_fd [open $csv_file w]
puts $csv_fd "variant,bit_width,target_ns,estimated_ns,latency_cycles,lut,ff,dsp,bram"

set variants {
    {baseline         none none}
    {unroll_mult2     none "unroll factor=2"}
    {unroll_mult_full none "unroll"}
    {unroll_cols2     "unroll factor=2" none}
    {pipe_cols_ii2    "pipeline II=2" none}
    {pipe_cols_ii1    "pipeline II=1" none}
    {pipe_ii1_unroll2 "pipeline II=1" "unroll factor=2"}
}

set bit_widths {32 16}

foreach bw $bit_widths {
    foreach v $variants {
        set vname [lindex $v 0]
        set cols_pragma [lindex $v 1]
        set mult_pragma [lindex $v 2]
        set full_name "${vname}_${bw}"

        puts "\n=== Synthesizing: $full_name ==="

        # Generate header
        set fd [open "$output_dir/matrix_mult.h" w]
        puts $fd "#include \"ap_axi_sdata.h\""
        puts $fd "#include \"hls_stream.h\""
        puts $fd "#include \"ap_int.h\""
        puts $fd "#define SIZE 5"
        puts $fd "#define ROWS SIZE"
        puts $fd "#define COLS SIZE"
        puts $fd "#define MULT_ACC SIZE"
        puts $fd "#define MAX_VAL 10"
        puts $fd "#define MIN_VAL 0"
        puts $fd "#define BIT_W $bw"
        puts $fd "typedef ap_axis<BIT_W,0,0,0> packet;"
        puts $fd "typedef ap_int<BIT_W> data;"
        puts $fd "typedef hls::stream<packet> stream_data;"
        puts $fd "void array_mult(stream_data &in_a, data in_b\[ROWS*COLS\], stream_data &result);"
        close $fd

        # Generate source
        set fd [open "$output_dir/matrix_mult_${full_name}.cpp" w]
        puts $fd "#include \"matrix_mult.h\""
        puts $fd "void array_mult(stream_data &in_a, data in_b\[ROWS*COLS\], stream_data &result) \{"
        puts $fd "  #pragma HLS INTERFACE s_axilite port=return bundle=CTRL"
        puts $fd "  #pragma HLS INTERFACE s_axilite port=in_b bundle=DATA_IN_B"
        puts $fd "  #pragma HLS INTERFACE axis port=in_a"
        puts $fd "  #pragma HLS INTERFACE axis port=result"
        puts $fd "  data i,j,k; packet mult_acc; packet in_a_store\[ROWS*COLS\];"
        puts $fd "  for(i=0;i<ROWS*COLS;i++) in_a.read(in_a_store\[i\]);"
        puts $fd "  ROWS_LOOP: for(i=0;i<ROWS;i++) \{"
        puts $fd "    COLS_LOOP: for(j=0;j<COLS;j++) \{"
        if {$cols_pragma ne "none"} { puts $fd "      #pragma HLS $cols_pragma" }
        puts $fd "      mult_acc.data=0;"
        puts $fd "      MULT_ACC_LOOP: for(k=0;k<MULT_ACC;k++) \{"
        if {$mult_pragma ne "none"} { puts $fd "        #pragma HLS $mult_pragma" }
        puts $fd "        mult_acc.data+=in_a_store\[i*ROWS+k\].data*in_b\[k*ROWS+j\];"
        puts $fd "        mult_acc.last=in_a_store\[i*ROWS+k\].last&(j==(COLS-1));"
        puts $fd "        mult_acc.keep=in_a_store\[i*ROWS+k\].keep;"
        puts $fd "        mult_acc.strb=in_a_store\[i*ROWS+k\].strb;"
        puts $fd "      \}"
        puts $fd "      result.write(mult_acc);"
        puts $fd "    \}"
        puts $fd "  \}"
        puts $fd "\}"
        close $fd

        # Run HLS
        catch {close_project}
        open_project -reset "hls_${full_name}"
        set_top array_mult
        add_files "$output_dir/matrix_mult_${full_name}.cpp" -cflags "-I$output_dir"
        add_files -tb "$script_dir/tb_matrix_mult.cpp" -cflags "-I$output_dir"
        open_solution -reset "sol1" -flow_target vivado
        set_part {xc7z020clg400-1}
        create_clock -period 10 -name default

        # C Simulation
        catch { csim_design }

        # C Synthesis
        if {[catch { csynth_design } err]} {
            puts "FAILED: $full_name — $err"
            puts $csv_fd "$full_name,$bw,FAILED,,,,,,"
            catch {close_project}
            continue
        }

        # Extract results
        set est "?"; set lat "?"; set lut "?"; set ff "?"; set dsp "?"; set bram "?"
        foreach rpt_path [list \
            "hls_${full_name}/sol1/syn/report/csynth.xml" \
            "hls_${full_name}/sol1/syn/report/array_mult_csynth.xml"] {
            if {[file exists $rpt_path]} {
                set rfd [open $rpt_path r]; set rc [read $rfd]; close $rfd
                regexp {<EstimatedClockPeriod>(.*?)</EstimatedClockPeriod>} $rc -> est
                regexp {<Best-caseLatency>(.*?)</Best-caseLatency>} $rc -> lat
                regexp {<LUT>(.*?)</LUT>} $rc -> lut
                regexp {<FF>(.*?)</FF>} $rc -> ff
                regexp {<DSP>(.*?)</DSP>} $rc -> dsp
                regexp {<BRAM_18K>(.*?)</BRAM_18K>} $rc -> bram
                break
            }
        }
        puts "  LUT=$lut FF=$ff DSP=$dsp BRAM=$bram Latency=$lat Est=$est ns"
        puts $csv_fd "$full_name,$bw,10,$est,$lat,$lut,$ff,$dsp,$bram"

        # Package IP for Lab 3 (fully unrolled inner loops, 32-bit)
        if {$vname eq "pipe_ii1_unroll2" && $bw == 32} {
            catch { export_design -format ip_catalog -output "$output_dir/array_mult_ip.zip" }
            puts "  >> Packaged IP for Lab 3"
        }

        catch {close_project}
    }
}

close $csv_fd
puts "\n============================================"
puts " DONE! Results: $csv_file"
puts "============================================"
