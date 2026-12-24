module modten (
    input clk,
    input nrst,
    output reg [3:0] count
);

    always @(negedge clk) begin
        if (!nrst) begin
            count <= 4'b0000;
        end
        else if (count >= 4'b1001) begin
            count <= 4'b0000;
        end
        else begin
            count <= count + 4'b0001;
        end
    end

endmodule
