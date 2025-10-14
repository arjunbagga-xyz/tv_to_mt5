import tkinter as tk
from tkinter import scrolledtext
import http.server
import socketserver
import threading
import socket

class WebhookListenerUI:
    def __init__(self, master):
        self.master = master
        master.title("TradingView Webhook Listener")

        self.label = tk.Label(master, text="Webhook URL:")
        self.label.pack()

        self.url_entry = tk.Entry(master, width=50)
        self.url_entry.pack()

        self.start_button = tk.Button(master, text="Start", command=self.start_server)
        self.start_button.pack()

        self.stop_button = tk.Button(master, text="Stop", command=self.stop_server, state=tk.DISABLED)
        self.stop_button.pack()

        self.log_area = scrolledtext.ScrolledText(master, width=60, height=10)
        self.log_area.pack()

        self.instructions_label = tk.Label(master, text="Leverage/Margin Instructions:")
        self.instructions_label.pack()

        self.instructions_text = tk.Label(master, text="""
        - Leverage is set by your broker in your MT5 account.
        - To control position size, use 'lots' for a fixed size or 'risk_usd' for dynamic sizing.
        - Example TradingView alert:
          action=buy
          symbol=EURUSD
          risk_usd=50
          sl=1.12345
          tp=1.12545
        - This risks $50 to calculate the lot size based on your stop loss.
        """, justify=tk.LEFT)
        self.instructions_text.pack()

        self.httpd = None
        self.server_thread = None

    def get_local_ip(self):
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        try:
            # doesn't even have to be reachable
            s.connect(('10.255.255.255', 1))
            IP = s.getsockname()[0]
        except Exception:
            IP = '127.0.0.1'
        finally:
            s.close()
        return IP

    def start_server(self):
        port = 8000
        handler = self.create_handler()
        self.httpd = socketserver.TCPServer(("", port), handler)

        ip = self.get_local_ip()
        self.url_entry.delete(0, tk.END)
        self.url_entry.insert(0, f"http://{ip}:{port}")

        self.log_message(f"Starting server on port {port}...")
        self.server_thread = threading.Thread(target=self.httpd.serve_forever)
        self.server_thread.daemon = True
        self.server_thread.start()

        self.start_button.config(state=tk.DISABLED)
        self.stop_button.config(state=tk.NORMAL)
        self.log_message("Server started.")

    def stop_server(self):
        if self.httpd:
            self.log_message("Stopping server...")
            self.httpd.shutdown()
            self.httpd.server_close()
            self.httpd = None
            self.start_button.config(state=tk.NORMAL)
            self.stop_button.config(state=tk.DISABLED)
            self.log_message("Server stopped.")

    def log_message(self, message):
        self.log_area.insert(tk.END, message + "\n")
        self.log_area.see(tk.END)

    def create_handler(self):
        listener_ui = self
        class CustomHandler(http.server.SimpleHTTPRequestHandler):
            def do_POST(self):
                content_length = int(self.headers['Content-Length'])
                post_data = self.rfile.read(content_length)

                # In a real application, you'd parse this data
                # and write it to the trade_signal.txt file.
                try:
                    with open("trade_signal.txt", "w") as f:
                        f.write(post_data.decode('utf-8'))

                    listener_ui.log_message(f"Received trade signal: {post_data.decode('utf-8')}")
                    self.send_response(200)
                    self.end_headers()
                    self.wfile.write(b"Signal received")
                except Exception as e:
                    listener_ui.log_message(f"Error processing signal: {e}")
                    self.send_response(500)
                    self.end_headers()
                    self.wfile.write(b"Error processing signal")


        return CustomHandler


if __name__ == "__main__":
    root = tk.Tk()
    app = WebhookListenerUI(root)
    root.mainloop()