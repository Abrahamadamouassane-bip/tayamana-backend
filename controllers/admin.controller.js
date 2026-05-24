// controllers/admin.controller.js
const bcrypt = require('bcryptjs');
const { pool } = require('../config/database');

// ── Générateur de code unique ─────────────────────────────
const generateCode = (length = 8) => {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  let code = '';
  for (let i = 0; i < length; i++) {
    code += chars.charAt(Math.floor(Math.random() * chars.length));
  }
  return code;
};

// ── ÉLÈVES ────────────────────────────────────────────────
exports.getStudents = async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT
        s.id,
        s.first_name,
        s.last_name,
        s.birth_date,
        s.gender,
        s.is_active,
        s.parent_id,
        s.student_user_id,
        c.id   AS class_id,
        c.name AS class_name,
        c.level,
        sy.label AS school_year,
        sy.id    AS school_year_id,
        u.full_name AS parent_name,
        u.phone     AS parent_phone
      FROM students s
      JOIN classes      c  ON s.class_id      = c.id
      JOIN school_years sy ON c.school_year_id = sy.id
      LEFT JOIN users   u  ON s.parent_id      = u.id
      WHERE s.is_active = 1
      ORDER BY c.name, s.last_name`
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error('getStudents:', err);
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.createStudent = async (req, res) => {
  const { firstName, lastName, birthDate, gender, classId, parentId } = req.body;
  try {
    const [result] = await pool.query(
      `INSERT INTO students
         (first_name, last_name, birth_date, gender, class_id, parent_id)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [firstName, lastName, birthDate || null, gender || null, classId, parentId || null]
    );
    res.status(201).json({ success: true, data: { id: result.insertId } });
  } catch (err) {
    console.error('createStudent:', err);
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.updateStudent = async (req, res) => {
  const { firstName, lastName, birthDate, gender, classId, parentId } = req.body;
  try {
    // Construction dynamique de la requête
    const fields = [];
    const values = [];

    if (firstName !== undefined) { fields.push('first_name = ?');  values.push(firstName); }
    if (lastName  !== undefined) { fields.push('last_name = ?');   values.push(lastName); }
    if (birthDate !== undefined) { fields.push('birth_date = ?');  values.push(birthDate || null); }
    if (gender    !== undefined) { fields.push('gender = ?');      values.push(gender); }
    if (classId   !== undefined) { fields.push('class_id = ?');    values.push(classId); }
    if (parentId  !== undefined) { fields.push('parent_id = ?');   values.push(parentId); }

    if (fields.length === 0) {
      return res.status(400).json({ success: false, message: 'Aucun champ à mettre à jour.' });
    }

    fields.push('updated_at = NOW()');
    values.push(req.params.id);

    await pool.query(
      `UPDATE students SET ${fields.join(', ')} WHERE id = ?`,
      values
    );
    res.json({ success: true, message: 'Élève mis à jour.' });
  } catch (err) {
    console.error('updateStudent:', err);
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.deleteStudent = async (req, res) => {
  try {
    await pool.query(
      `UPDATE students SET is_active = 0 WHERE id = ?`,
      [req.params.id]
    );
    res.json({ success: true, message: 'Élève archivé.' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

// ── CLASSES ───────────────────────────────────────────────
exports.getClasses = async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT
        c.id, c.name, c.level, c.section,
        sy.label AS school_year,
        u.full_name AS teacher_name,
        COUNT(s.id) AS student_count
      FROM classes c
      JOIN school_years sy ON c.school_year_id = sy.id
      LEFT JOIN users    u ON c.teacher_id      = u.id
      LEFT JOIN students s ON s.class_id = c.id AND s.is_active = 1
      WHERE c.is_active = 1
      GROUP BY c.id
      ORDER BY c.level, c.name
    `);
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.createClass = async (req, res) => {
  const { name, level, section, schoolYearId, teacherId } = req.body;
  try {
    const [result] = await pool.query(
      `INSERT INTO classes (name, level, section, school_year_id, teacher_id)
       VALUES (?, ?, ?, ?, ?)`,
      [name, level, section || null, schoolYearId, teacherId || null]
    );
    res.status(201).json({ success: true, data: { id: result.insertId } });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

// ── ENSEIGNANTS ───────────────────────────────────────────
exports.getTeachers = async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT id, full_name, phone, email, subject, is_active
      FROM users
      WHERE role = 'teacher'
      ORDER BY full_name
    `);
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.createTeacher = async (req, res) => {
  const { fullName, phone, email, subject, password } = req.body;
  try {
    const hashedPw = await bcrypt.hash(
      password || 'Tayamana123!',
      parseInt(process.env.BCRYPT_ROUNDS) || 12
    );
    const [result] = await pool.query(
      `INSERT INTO users
         (full_name, phone, email, subject, password_hash, role, is_first_login)
       VALUES (?, ?, ?, ?, ?, 'teacher', 0)`,
      [fullName, phone, email || null, subject, hashedPw]
    );
    res.status(201).json({ success: true, data: { id: result.insertId } });
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        success: false,
        message: 'Ce numéro de téléphone existe déjà.',
      });
    }
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.deleteTeacher = async (req, res) => {
  try {
    await pool.query(
      `UPDATE users SET is_active = 0 WHERE id = ? AND role = 'teacher'`,
      [req.params.id]
    );
    res.json({ success: true, message: 'Enseignant désactivé.' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

// ── PAIEMENTS ─────────────────────────────────────────────
exports.getPayments = async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT
        p.id, p.amount, p.tranche, p.payment_date, p.payment_method,
        s.first_name, s.last_name,
        u.full_name AS parent_name
      FROM payments p
      JOIN students s ON p.student_id = s.id
      JOIN users    u ON s.parent_id  = u.id
      ORDER BY p.payment_date DESC
    `);
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.recordPayment = async (req, res) => {
  const { studentId, amount, tranche, paymentMethod, notes } = req.body;
  try {
    const [sy] = await pool.query(
      `SELECT id FROM school_years WHERE is_active = 1 LIMIT 1`
    );
    const schoolYearId = sy.length > 0 ? sy[0].id : 1;

    const [result] = await pool.query(
      `INSERT INTO payments
         (student_id, school_year_id, amount, tranche, payment_method, notes, recorded_by)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [studentId, schoolYearId, amount, tranche || 1,
       paymentMethod || 'cash', notes || null, req.user.id]
    );
    res.status(201).json({ success: true, data: { id: result.insertId } });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

// ── CODES UNIQUES ─────────────────────────────────────────
exports.generateParentCode = async (req, res) => {
  const { fullName, phone, studentId } = req.body;
  try {
    // Génère un code unique sans doublon
    let code;
    let exists = true;
    while (exists) {
      code = generateCode(8);
      const [check] = await pool.query(
        `SELECT id FROM users WHERE unique_code = ?`,
        [code]
      );
      exists = check.length > 0;
    }

    const [result] = await pool.query(
      `INSERT INTO users (full_name, phone, unique_code, role, is_first_login)
       VALUES (?, ?, ?, 'parent', 1)`,
      [fullName, phone, code]
    );

    if (studentId) {
      await pool.query(
        `UPDATE students SET parent_id = ? WHERE id = ?`,
        [result.insertId, studentId]
      );
    }

    res.status(201).json({
      success: true,
      message: 'Code généré avec succès.',
      data: { parentId: result.insertId, code },
    });
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        success: false,
        message: 'Ce numéro de téléphone existe déjà.',
      });
    }
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

// ── ANNÉES SCOLAIRES ──────────────────────────────────────
exports.getSchoolYears = async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT id, label, start_date, end_date, is_active
       FROM school_years
       ORDER BY start_date DESC`
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.createSchoolYear = async (req, res) => {
  const { label, startDate, endDate } = req.body;
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    await conn.query(`UPDATE school_years SET is_active = 0`);
    const [result] = await conn.query(
      `INSERT INTO school_years (label, start_date, end_date, is_active)
       VALUES (?, ?, ?, 1)`,
      [label, startDate, endDate]
    );
    await conn.commit();
    res.status(201).json({ success: true, data: { id: result.insertId } });
  } catch (err) {
    await conn.rollback();
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  } finally {
    conn.release();
  }
};

exports.promoteStudents = async (req, res) => {
  const { schoolYearId, promotions } = req.body;
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    for (const p of promotions) {
      await conn.query(
        `INSERT INTO student_history
           (student_id, class_id, school_year_id, status)
         SELECT id, class_id, ?, ?
         FROM students WHERE id = ?`,
        [schoolYearId, p.status || 'promoted', p.studentId]
      );
      await conn.query(
        `UPDATE students SET class_id = ?, updated_at = NOW() WHERE id = ?`,
        [p.newClassId, p.studentId]
      );
    }
    await conn.commit();
    res.json({
      success: true,
      message: `${promotions.length} élève(s) traité(s).`,
    });
  } catch (err) {
    await conn.rollback();
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  } finally {
    conn.release();
  }
};
// ── NOTIFICATIONS ─────────────────────────────────────────
exports.getNotices = async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT n.*, u.full_name AS author
      FROM notices n
      JOIN users u ON n.published_by = u.id
      ORDER BY n.created_at DESC
    `);
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.createNotice = async (req, res) => {
  const { title, content, type, targetRole, isActive } = req.body;
  try {
    const [result] = await pool.query(`
      INSERT INTO notices (title, content, type, target_role, is_active, published_by)
      VALUES (?, ?, ?, ?, ?, ?)
    `, [title, content, type || 'info', targetRole || 'all', isActive ?? 1, req.user.id]);
    res.status(201).json({ success: true, data: { id: result.insertId } });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.updateNotice = async (req, res) => {
  const { title, content, type, targetRole, isActive } = req.body;
  try {
    await pool.query(`
      UPDATE notices
      SET title = ?, content = ?, type = ?, target_role = ?, is_active = ?
      WHERE id = ?
    `, [title, content, type, targetRole, isActive ?? 1, req.params.id]);
    res.json({ success: true, message: 'Notification mise à jour.' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.deleteNotice = async (req, res) => {
  try {
    await pool.query(`DELETE FROM notices WHERE id = ?`, [req.params.id]);
    res.json({ success: true, message: 'Notification supprimée.' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.toggleNotice = async (req, res) => {
  const { isActive } = req.body;
  try {
    await pool.query(`UPDATE notices SET is_active = ? WHERE id = ?`, [isActive, req.params.id]);
    res.json({ success: true, message: 'Statut mis à jour.' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

// ── JUSTIFIER ABSENCE ─────────────────────────────────────
exports.justifyAbsence = async (req, res) => {
  const { studentId, classId, date, reason } = req.body;
  try {
    await pool.query(`
      UPDATE attendance
      SET status = 'excused', reason = ?
      WHERE student_id = ? AND class_id = ? AND date = ?
    `, [reason, studentId, classId, date]);
    res.json({ success: true, message: 'Absence justifiée.' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

// ── MODIFIER ENSEIGNANT ───────────────────────────────────
exports.updateTeacher = async (req, res) => {
  const { fullName, subject, isTutor, tutorType, tutorHourlyRate, tutorAvailability } = req.body;
  try {
    await pool.query(`
      UPDATE users
      SET full_name = ?, subject = ?, is_tutor = ?,
          tutor_type = ?, tutor_hourly_rate = ?, tutor_availability = ?,
          updated_at = NOW()
      WHERE id = ? AND role = 'teacher'
    `, [fullName, subject, isTutor || 0, tutorType || null, tutorHourlyRate || null, tutorAvailability || null, req.params.id]);
    res.json({ success: true, message: 'Enseignant mis à jour.' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

// ── AFFECTER ENSEIGNANT À CLASSE ──────────────────────────
exports.assignTeacher = async (req, res) => {
  const { teacherId, classId, subject, isPrincipal } = req.body;
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();

    // Si prof principal → met à jour la classe
    if (isPrincipal) {
      await conn.query(
        `UPDATE classes SET teacher_id = ?, updated_at = NOW() WHERE id = ?`,
        [teacherId, classId]
      );
    }

    // Dans tous les cas → enregistre dans class_teachers
    await conn.query(`
      INSERT INTO class_teachers (class_id, teacher_id, subject)
      VALUES (?, ?, ?)
      ON DUPLICATE KEY UPDATE subject = VALUES(subject)
    `, [classId, teacherId, subject]);

    await conn.commit();
    res.status(201).json({ success: true, message: 'Enseignant affecté.' });
  } catch (err) {
    await conn.rollback();
    console.error('assignTeacher:', err);
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  } finally {
    conn.release();
  }
};

exports.getStudentGrades = async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT
        g.subject,
        g.trimester,
        ROUND(SUM(g.value * g.coefficient) / SUM(g.coefficient), 2) AS average,
        MAX(g.value) AS max_grade,
        MIN(g.value) AS min_grade,
        COUNT(g.id)  AS grade_count
      FROM grades g
      JOIN school_years sy ON g.school_year_id = sy.id AND sy.is_active = 1
      WHERE g.student_id = ?
      GROUP BY g.subject, g.trimester
      ORDER BY g.subject
    `, [req.params.id]);
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.getStudentAbsences = async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT
        a.id, a.date, a.status, a.reason,
        u.full_name AS teacher_name
      FROM attendance a
      JOIN users u ON a.marked_by = u.id
      WHERE a.student_id = ?
        AND a.status IN ('absent', 'late', 'excused')
      ORDER BY a.date DESC
    `, [req.params.id]);
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.getStudentPayments = async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT
        p.id, p.amount, p.tranche, p.payment_date, p.payment_method,
        sy.label AS school_year
      FROM payments p
      JOIN school_years sy ON p.school_year_id = sy.id
      WHERE p.student_id = ?
      ORDER BY p.payment_date DESC
    `, [req.params.id]);
    res.json({ success: true, data: rows });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};
exports.getParents = async (req, res) => {
  try {
    const [rows] = await pool.query(`
      SELECT
        u.id,
        u.full_name,
        u.phone,
        u.email,
        u.is_active,
        u.created_at,
        COUNT(s.id) AS children_count,
        GROUP_CONCAT(
          CONCAT(s.first_name, ' ', s.last_name)
          ORDER BY s.first_name
          SEPARATOR ', '
        ) AS children_names
      FROM users u
      LEFT JOIN students s ON s.parent_id = u.id AND s.is_active = 1
      WHERE u.role = 'parent'
      GROUP BY
        u.id,
        u.full_name,
        u.phone,
        u.email,
        u.is_active,
        u.created_at
      ORDER BY u.full_name`
    );
    res.json({ success: true, data: rows });
  } catch (err) {
    console.error('getParents:', err);
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.assignStudentToParent = async (req, res) => {
  const { parentId } = req.body;
  try {
    await pool.query(
      `UPDATE students SET parent_id = ?, updated_at = NOW() WHERE id = ?`,
      [parentId, req.params.id]
    );
    res.json({ success: true, message: 'Parent assigné.' });
  } catch (err) {
    console.error('assignStudentToParent:', err);
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }

  // ── PARAMÈTRES ────────────────────────────────────────────
exports.getSettings = async (req, res) => {
  try {
    const [rows] = await pool.query(`SELECT setting_key, setting_value FROM school_settings`);
    const settings = {};
    rows.forEach(r => { settings[r.setting_key] = r.setting_value; });
    res.json({ success: true, data: settings });
  } catch (err) {
    console.error('getSettings:', err);
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

exports.updateSettings = async (req, res) => {
  const settings = req.body;
  const conn     = await pool.getConnection();
  try {
    await conn.beginTransaction();
    for (const [key, value] of Object.entries(settings)) {
      await conn.query(`
        INSERT INTO school_settings (setting_key, setting_value)
        VALUES (?, ?)
        ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value)
      `, [key, value]);
    }
    await conn.commit();
    res.json({ success: true, message: 'Paramètres sauvegardés.' });
  } catch (err) {
    await conn.rollback();
    console.error('updateSettings:', err);
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  } finally {
    conn.release();
  }
};

exports.changePassword = async (req, res) => {
  const { currentPassword, newPassword } = req.body;
  try {
    const [rows] = await pool.query(
      `SELECT password_hash FROM users WHERE id = ?`,
      [req.user.id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Utilisateur introuvable.' });
    }
    const match = await bcrypt.compare(currentPassword, rows[0].password_hash);
    if (!match) {
      return res.status(401).json({ success: false, message: 'Mot de passe actuel incorrect.' });
    }
    const hashed = await bcrypt.hash(newPassword, 12);
    await pool.query(
      `UPDATE users SET password_hash = ?, updated_at = NOW() WHERE id = ?`,
      [hashed, req.user.id]
    );
    res.json({ success: true, message: 'Mot de passe modifié.' });
  } catch (err) {
    console.error('changePassword:', err);
    res.status(500).json({ success: false, message: 'Erreur serveur.' });
  }
};

};