# A WebSocket link to the relay server: JSON text for room control, binary Godot values for match data.
extends Node

var ws: WebSocketPeer = null
var state := "off"   # off, connecting, open, closed
var inbox: Array = []
var t := 0.0

func open(url: String) -> void:
    close()
    ws = WebSocketPeer.new()
    ws.inbound_buffer_size = 1 << 20
    ws.outbound_buffer_size = 1 << 20
    ws.max_queued_packets = 8192
    var err = ws.connect_to_url(url)
    state = "connecting" if err == OK else "closed"
    t = 0.0

func close() -> void:
    if ws != null:
        ws.close()
    ws = null
    state = "off"
    inbox.clear()

func poll(dt: float) -> void:
    if ws == null:
        return
    t += dt
    ws.poll()
    var st = ws.get_ready_state()
    if st == WebSocketPeer.STATE_OPEN or st == WebSocketPeer.STATE_CLOSING:
        if st == WebSocketPeer.STATE_OPEN:
            state = "open"
        while ws.get_available_packet_count() > 0:
            var pk = ws.get_packet()
            if ws.was_string_packet():
                var d = JSON.parse_string(pk.get_string_from_utf8())
                if d is Dictionary:
                    inbox.append({"ctrl": d})
            else:
                var v = bytes_to_var(pk)
                if v is Dictionary:
                    inbox.append({"data": v})
    elif st == WebSocketPeer.STATE_CLOSED:
        state = "closed"
    elif st == WebSocketPeer.STATE_CONNECTING and t > 90.0:
        state = "closed"

func ctrl(d: Dictionary) -> void:
    if ws != null and state == "open":
        ws.send_text(JSON.stringify(d))

func data(v: Dictionary) -> void:
    if ws != null and state == "open":
        ws.send(var_to_bytes(v), WebSocketPeer.WRITE_MODE_BINARY)
