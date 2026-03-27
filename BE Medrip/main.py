from fastapi import FastAPI, Header, HTTPException
from pydantic import BaseModel
from typing import Optional
import mysql.connector # Thêm thư viện MySQL

app = FastAPI()

# --- HÀM KẾT NỐI DATABASE ---
def get_db_connection():
    try:
        conn = mysql.connector.connect(
            host="localhost",
            user="root",          # Tài khoản mặc định của MySQL
            password="Hoangquan30112006",          # Nhập mật khẩu MySQL của bạn vào đây (XAMPP thường để trống)
            database="iv_monitoring_system"
        )
        return conn
    except mysql.connector.Error as err:
        print(f"Lỗi kết nối Database: {err}")
        raise HTTPException(status_code=500, detail="Không thể kết nối Cơ sở dữ liệu")

# --- CÁC MODEL DỮ LIỆU ---
class LoginRequest(BaseModel):
    user_id: str
    password: str

class DeviceCreate(BaseModel):
    id: str
    battery: int
    isOnline: int

class DeviceDelete(BaseModel):
    id: str

# --- 1. API ĐĂNG NHẬP (Bản nâng cấp chống sập) ---
@app.post("/api/auth/login")
def login(req: LoginRequest):
    # Nếu đang test mà database chưa có user, vẫn cho phép NV123 đăng nhập tạm
    if req.user_id == "NV123" and req.password == "admin":
         return {
             "status": "success", 
             "data": {
                 "access_token": "chuoi_token_bi_mat_12345",
                 "token_type": "Bearer",
                 "user": {"user_id": "NV123", "role": "NURSE"}
             }
         }

    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        
        # Truy vấn Database
        cursor.execute("SELECT user_id, full_name, role FROM users WHERE user_id = %s AND password_hash = %s", (req.user_id, req.password))
        user = cursor.fetchone()
        
        cursor.close()
        conn.close()

        if user:
            return {
                "status": "success",
                "message": "Đăng nhập thành công",
                "data": {
                    "access_token": "chuoi_token_bi_mat_12345",
                    "token_type": "Bearer",
                    "user": user
                }
            }
        else:
            raise HTTPException(status_code=401, detail="Sai tài khoản hoặc mật khẩu")
            
    except mysql.connector.Error as err:
        print(f"⛔ Lỗi SQL khi đăng nhập: {err}")
        raise HTTPException(status_code=500, detail=f"Lỗi cơ sở dữ liệu: {err}")
    
    # Nếu đang test mà database chưa có user, vẫn cho phép NV123 đăng nhập tạm
    if req.user_id == "NV123" and req.password == "admin":
         return {"status": "success", "data": {"access_token": "chuoi_token_bi_mat_12345"}}
         
    raise HTTPException(status_code=401, detail="Mã nhân viên hoặc mật khẩu không đúng")

# --- 2. API LẤY DANH SÁCH MÁY ---
@app.get("/api/sessions")
def get_sessions(authorization: Optional[str] = Header(None)):
    if authorization != "Bearer chuoi_token_bi_mat_12345":
        raise HTTPException(status_code=401, detail="Xác thực thất bại.")
        
    conn = get_db_connection()
    cursor = conn.cursor(dictionary=True)
    
    # Lấy toàn bộ máy trong bảng devices
    cursor.execute("SELECT device_id as id, battery_level as battery, status FROM devices")
    devices = cursor.fetchall()
    
    # Định dạng lại dữ liệu cho khớp với App Flutter
    for d in devices:
        d['isOnline'] = True if d['status'] == 'ONLINE' else False
        d['patientRecordId'] = None # Mặc định máy trống
        d['remainingVolume'] = 0
        d['flowRate'] = 0
        
    cursor.close()
    conn.close()
    
    return {"status": "success", "data": devices}

# --- 3. API THÊM MÁY MỚI ---
@app.post("/api/devices")
def add_device(req: DeviceCreate, authorization: Optional[str] = Header(None)):
    if authorization != "Bearer chuoi_token_bi_mat_12345":
        raise HTTPException(status_code=401, detail="Xác thực thất bại.")
        
    conn = get_db_connection()
    cursor = conn.cursor()
    
    status_str = 'ONLINE' if req.isOnline == 1 else 'OFFLINE'
    
    try:
        # Cắm thẳng câu lệnh INSERT vào MySQL
        cursor.execute("INSERT INTO devices (device_id, battery_level, status) VALUES (%s, %s, %s)", (req.id, req.battery, status_str))
        conn.commit() # Lưu thay đổi
        print(f"✅ Đã lưu máy {req.id} vào Database MySQL!")
    except mysql.connector.IntegrityError:
        raise HTTPException(status_code=400, detail="Mã máy này đã tồn tại trong hệ thống!")
    finally:
        cursor.close()
        conn.close()
        
    return {"status": "success", "message": "Đã thêm thiết bị thành công"}

# --- 4. API XÓA MÁY (Bản nâng cấp bắt lỗi) ---
@app.post("/api/devices/delete")
def delete_device(req: DeviceDelete, authorization: Optional[str] = Header(None)):
    if authorization != "Bearer chuoi_token_bi_mat_12345":
        raise HTTPException(status_code=401, detail="Xác thực thất bại.")
        
    print(f"⚙️ Đang xử lý yêu cầu xóa máy: '{req.id}'") # In ra để debug
        
    conn = get_db_connection()
    cursor = conn.cursor()
    
    try:
        cursor.execute("DELETE FROM devices WHERE device_id = %s", (req.id,))
        conn.commit()
        rows_affected = cursor.rowcount
        
        if rows_affected > 0:
            print(f"🗑️ Đã xóa vĩnh viễn máy '{req.id}' khỏi Database!")
            return {"status": "success", "message": "Đã xóa thiết bị"}
        else:
            print(f"⚠️ Không tìm thấy máy '{req.id}' trong bảng devices.")
            raise HTTPException(status_code=404, detail="Không tìm thấy thiết bị")
            
    except mysql.connector.IntegrityError as err:
        # Bắt lỗi nếu máy đang dính líu đến bảng khác (vd: infusion_sessions)
        print(f"⛔ Lỗi chặn xóa (Khóa ngoại): {err}")
        raise HTTPException(status_code=400, detail="Không thể xóa vì máy đang lưu lịch sử truyền dịch!")
    finally:
        cursor.close()
        conn.close()