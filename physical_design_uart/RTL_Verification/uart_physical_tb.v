`timescale 1ns / 1ps

module uart_physical_tb;

reg clk = 0;
reg rst = 1;

reg [7:0] s_axis_tdata = 0;
reg s_axis_tvalid = 0;
wire s_axis_tready;

wire [7:0] m_axis_tdata;
wire m_axis_tvalid;
reg m_axis_tready = 0;

reg rxd_manual = 1;
reg loopback_en = 0;
wire rxd;
wire txd;

wire tx_busy;
wire rx_busy;
wire rx_overrun_error;
wire rx_frame_error;

reg frame_error_seen = 0;
reg overrun_error_seen = 0;

reg [7:0] expected_data;
reg [7:0] byte_value;

integer i;
integer n;

assign rxd = loopback_en ? txd : rxd_manual;

always #5 clk = ~clk;

uart #(
    .DATA_WIDTH(8)
) dut (
    .clk(clk),
    .rst(rst),

    .s_axis_tdata(s_axis_tdata),
    .s_axis_tvalid(s_axis_tvalid),
    .s_axis_tready(s_axis_tready),

    .m_axis_tdata(m_axis_tdata),
    .m_axis_tvalid(m_axis_tvalid),
    .m_axis_tready(m_axis_tready),

    .rxd(rxd),
    .txd(txd),

    .tx_busy(tx_busy),
    .rx_busy(rx_busy),
    .rx_overrun_error(rx_overrun_error),
    .rx_frame_error(rx_frame_error),

    .prescale(16'd1)
);

// Capture one-cycle error pulses.
always @(posedge clk) begin
    if (rst) begin
        frame_error_seen <= 0;
        overrun_error_seen <= 0;
    end else begin
        if (rx_frame_error)
            frame_error_seen <= 1;

        if (rx_overrun_error)
            overrun_error_seen <= 1;
    end
end

// Send one byte through the AXI transmitter.
task send_tx_byte;
    input [7:0] value;
    begin
        wait(s_axis_tready);

        @(negedge clk);
        s_axis_tdata = value;
        s_axis_tvalid = 1;

        @(negedge clk);
        s_axis_tvalid = 0;
    end
endtask

// Check UART TX start, data and stop bits.
task check_tx_byte;
    input [7:0] value;
    begin
        wait(tx_busy);

        // Check start bit near its midpoint.
        repeat(4) @(posedge clk);
        #1;
        if (txd !== 1'b0)
            $fatal(1, "F2 FAIL: Invalid start bit");

        // Check eight LSB-first data bits.
        for (i = 0; i < 8; i = i + 1) begin
            repeat(8) @(posedge clk);
            #1;
            if (txd !== value[i])
                $fatal(1, "F2 FAIL: Data bit %0d mismatch", i);
        end

        // Check stop bit.
        repeat(8) @(posedge clk);
        #1;
        if (txd !== 1'b1)
            $fatal(1, "F2 FAIL: Invalid stop bit");

        $display("F2 PASS: UART TX byte 0x%02h", value);
    end
endtask

// Send a serial frame to the UART receiver.
// stop_value = 1 for a valid frame, 0 for a framing error.
task send_rx_frame;
    input [7:0] value;
    input stop_value;
    begin
        @(negedge clk);
        rxd_manual = 0;

        // Start bit.
        repeat(8) @(negedge clk);

        // Eight data bits, LSB first.
        for (i = 0; i < 8; i = i + 1) begin
            rxd_manual = value[i];
            repeat(8) @(negedge clk);
        end

        // Stop bit.
        rxd_manual = stop_value;
        repeat(8) @(negedge clk);

        rxd_manual = 1;
    end
endtask

initial begin

    $display("\n======================================");
    $display("UART PHYSICAL DESIGN - RTL REGRESSION");
    $display("======================================");

    // F1: Reset verification.
    rst = 1;
    repeat(5) @(posedge clk);

    @(negedge clk);
    rst = 0;

    repeat(3) @(posedge clk);
    #1;

    if (txd !== 1'b1 ||
        m_axis_tvalid !== 1'b0 ||
        tx_busy !== 1'b0 ||
        rx_busy !== 1'b0 ||
        rx_frame_error !== 1'b0 ||
        rx_overrun_error !== 1'b0)
        $fatal(1, "F1 FAIL: Reset verification");

    $display("F1 PASS: Reset verification");

    // F2: Transmitter verification.
    loopback_en = 0;
    rxd_manual = 1;

    expected_data = 8'hA5;
    send_tx_byte(expected_data);
    check_tx_byte(expected_data);

    // F3: Receiver verification.
    m_axis_tready = 0;
    send_rx_frame(8'h3C, 1'b1);

    wait(m_axis_tvalid);
    #1;

    if (m_axis_tdata !== 8'h3C)
        $fatal(1, "F3 FAIL: RX data mismatch");

    $display("F3 PASS: UART RX byte 0x%02h", m_axis_tdata);

    @(negedge clk);
    m_axis_tready = 1;

    @(negedge clk);
    m_axis_tready = 0;

    // F4: 256-byte TX-to-RX loopback.
    loopback_en = 1;
    m_axis_tready = 0;

    for (n = 0; n < 256; n = n + 1) begin

        byte_value = (n * 73 + 19) & 8'hFF;

        send_tx_byte(byte_value);

        wait(m_axis_tvalid);
        #1;

        if (m_axis_tdata !== byte_value)
            $fatal(1,
                "F4 FAIL: Byte %0d expected %02h received %02h",
                n, byte_value, m_axis_tdata);

        @(negedge clk);
        m_axis_tready = 1;

        @(negedge clk);
        m_axis_tready = 0;
    end

    $display("F4 PASS: 256-byte UART loopback, zero mismatches");

    // Disable loopback for receiver error tests.
    loopback_en = 0;
    rxd_manual = 1;

    repeat(5) @(posedge clk);

    // F5: Framing error verification.
    frame_error_seen = 0;
    m_axis_tready = 0;

    send_rx_frame(8'h55, 1'b0);

    repeat(12) @(posedge clk);
    #1;

    if (!frame_error_seen)
        $fatal(1, "F5 FAIL: Framing error was not detected");

    if (m_axis_tvalid)
        $fatal(1, "F5 FAIL: Invalid frame produced valid data");

    $display("F5 PASS: UART framing error detected");

    // Reset UART to isolate F6 from the preceding framing-error test.
    @(negedge clk);
    rst = 1;
    repeat(3) @(posedge clk);
    @(negedge clk);
    rst = 0;
    repeat(3) @(posedge clk);

    // F6: Overrun error verification.
    overrun_error_seen = 0;
    m_axis_tready = 0;

    // First byte remains pending because ready is low.
    send_rx_frame(8'h12, 1'b1);
    wait(m_axis_tvalid);

    if (m_axis_tdata !== 8'h12)
        $fatal(1, "F6 FAIL: First RX byte mismatch");

    // Second byte arrives before the first is consumed.
    send_rx_frame(8'h34, 1'b1);

    repeat(2) @(posedge clk);
    #1;

    if (!overrun_error_seen)
        $fatal(1, "F6 FAIL: Overrun error was not detected");

    if (!m_axis_tvalid)
        $fatal(1, "F6 FAIL: RX valid unexpectedly cleared");

    if (m_axis_tdata !== 8'h34)
        $fatal(1, "F6 FAIL: Second RX byte mismatch");

    $display("F6 PASS: UART overrun error detected");

    $display("\n======================================");
    $display("ALL UART RTL TESTS COMPLETED");
    $display("======================================");

    $finish;
end

// Simulation watchdog.
initial begin
    #1000000;
    $fatal(1, "TIMEOUT: UART regression did not complete");
end

endmodule
