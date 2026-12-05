# Check arguments
if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <rtl_file1> [rtl_file2 ...] <tb_file>"
    exit 1
fi

# Last argument is the testbench
TB_FILE="${@: -1}"
TB_NAME="${TB_FILE%.sv}"

# All preceding arguments are RTL files
RTL_FILES=()
for file in "${@:1:$#-1}"; do
    RTL_FILES+=("rtl/$file")
done

# Compile
iverilog -g2012 -Wall -o "sim/${TB_NAME}_sim" \
    "${RTL_FILES[@]}" \
    "tb/$TB_FILE"

# Run simulation
#change the directory so the output file can be generated under the sim folder
cd ./sim
time vvp "${TB_NAME}_sim" +wave

