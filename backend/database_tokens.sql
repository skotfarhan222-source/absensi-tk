-- Jalankan sekali setelah mengimpor absensi_tk.sql.
USE absensi_tk;
CREATE TABLE IF NOT EXISTS api_tokens (
 id_token INT AUTO_INCREMENT PRIMARY KEY,
 id_user INT NOT NULL,
 token_hash CHAR(64) NOT NULL UNIQUE,
 expires_at DATETIME NOT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY (id_user) REFERENCES users(id_user) ON DELETE CASCADE
) ENGINE=InnoDB;
