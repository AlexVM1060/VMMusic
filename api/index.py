
from http.server import BaseHTTPRequestHandler
import json
from yt_dlp import YoutubeDL
import urllib.parse
import os

class handler(BaseHTTPRequestHandler):

    def do_GET(self):
        s = self.path
        query_components = dict(urllib.parse.parse_qsl(urllib.parse.urlsplit(s).query))
        video_url = query_components.get("query")
        
        if not video_url:
            self.send_response(400)
            self.send_header('Content-type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({"error": "Missing video URL. Use ?query=<youtube_url>"}).encode())
            return

        # FINAL PIECE: Use the cookies file to authenticate with YouTube
        # Vercel places the project files in /var/task/
        cookie_file_path = os.path.join('/var/task/', 'cookies.txt')

        if not os.path.exists(cookie_file_path):
            self.send_response(500)
            self.send_header('Content-type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({"error": "Server is missing the cookies.txt file."}).encode())
            return

        try:
            ydl_opts = {
                'format': 'bestaudio/best',
                'geturl': True,
                'nocheckcertificate': True,
                'quiet': True,
                'no_warnings': True,
                # Here we tell yt-dlp to use our identity
                'cookiefile': cookie_file_path,
            }

            with YoutubeDL(ydl_opts) as ydl:
                info_dict = ydl.extract_info(video_url, download=False)
                audio_url = info_dict.get("url", None)

                if audio_url:
                    self.send_response(200)
                    self.send_header('Content-type', 'application/json')
                    self.end_headers()
                    response_data = {"info": {"url": audio_url}}
                    self.wfile.write(json.dumps(response_data).encode())
                else:
                    self.send_response(404)
                    self.send_header('Content-type', 'application/json')
                    self.end_headers()
                    self.wfile.write(json.dumps({"error": "Could not extract audio URL."}).encode())

        except Exception as e:
            self.send_response(500)
            self.send_header('Content-type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({"error": str(e)}).encode())
        return
