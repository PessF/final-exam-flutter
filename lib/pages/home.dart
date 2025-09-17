import 'package:flutter/material.dart';
import 'package:flutter_application_1/pages/AddEditBookPage.dart';
import 'package:flutter_application_1/pages/profile.dart';
import 'package:flutter_application_1/pages/setting.dart';
import '../database/database_helper.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  List<Map<String, dynamic>> books = [];
  List<Map<String, dynamic>> filteredBooks = [];
  String searchQuery = "";
  String filter = "all"; // all, borrowed, available
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _loadBooks();
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadBooks() async {
    final data = await DatabaseHelper().getAllBooks();
    setState(() {
      books = data;
      _applyFilter();
    });
  }

  void _applyFilter() {
    setState(() {
      if (searchQuery.isEmpty) {
        filteredBooks = books; // แสดงหนังสือทั้งหมด ถ้า search ว่าง
      } else {
        filteredBooks = books.where((book) {
          final matchesSearch =
              book['title'].toLowerCase().contains(searchQuery.toLowerCase()) ||
                  book['author']
                      .toLowerCase()
                      .contains(searchQuery.toLowerCase()) ||
                  (book['category'] ?? '')
                      .toLowerCase()
                      .contains(searchQuery.toLowerCase());

          if (filter == "borrowed") {
            return matchesSearch && book['isBorrowed'] == 1;
          } else if (filter == "available") {
            return matchesSearch && book['isBorrowed'] == 0;
          }
          return matchesSearch;
        }).toList();
      }
    });
  }

  Future<void> _toggleBorrow(int id, int currentStatus) async {
    final book = books.firstWhere((b) => b['id'] == id);

    if (currentStatus == 0) {
      // ถ้ายังไม่ได้ถูกยืม ให้ถามชื่อคนยืมก่อน
      final TextEditingController _borrowerController = TextEditingController();
      final result = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: Colors.white,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.person_add, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              const Text('กรอกชื่อผู้ยืม', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: TextField(
            controller: _borrowerController,
            decoration: InputDecoration(
              hintText: 'ชื่อผู้ยืม',
              filled: true,
              fillColor: Colors.grey[50],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF1E3A8A), width: 2),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text('ยกเลิก', style: TextStyle(color: Colors.grey)),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, _borrowerController.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('ยืนยัน', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      );

      if (result == null || result.trim().isEmpty) {
        // ถ้าไม่ได้กรอกชื่อหรือยกเลิก
        return;
      }

      // อัปเดต database พร้อมชื่อผู้ยืม
      await DatabaseHelper().updateBook({
        'id': id,
        'title': book['title'],
        'author': book['author'],
        'category': book['category'],
        'publishedYear': book['publishedYear'],
        'isBorrowed': 1,
        'borrowerName': result.trim(),
        'borrowDate': DateTime.now().toIso8601String(),
        'dueDate':
            DateTime.now().add(const Duration(days: 7)).toIso8601String(),
      });

      _loadBooks();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text("คุณยืมหนังสือแล้ว 📖"),
            ],
          ),
          backgroundColor: Colors.green[600],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      // คืนหนังสือ
      await DatabaseHelper().updateBook({
        'id': id,
        'title': book['title'],
        'author': book['author'],
        'category': book['category'],
        'publishedYear': book['publishedYear'],
        'isBorrowed': 0,
        'borrowerName': null,
        'borrowDate': null,
        'dueDate': null,
      });

      _loadBooks();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text("คุณคืนหนังสือแล้ว ✅"),
            ],
          ),
          backgroundColor: Colors.blue[600],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _deleteBook(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.warning, color: Colors.red[600], size: 20),
            ),
            const SizedBox(width: 12),
            const Text('ยืนยันการลบ'),
          ],
        ),
        content: const Text('คุณแน่ใจหรือไม่ที่จะลบหนังสือเล่มนี้?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก', style: TextStyle(color: Colors.grey)),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.red[600],
              borderRadius: BorderRadius.circular(8),
            ),
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('ลบ', style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await DatabaseHelper().deleteBook(id);
      _loadBooks();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.delete_sweep, color: Colors.white),
              SizedBox(width: 8),
              Text("ลบหนังสือเรียบร้อย 🗑️"),
            ],
          ),
          backgroundColor: Colors.red[600],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _openAddEditPage({Map<String, dynamic>? book}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditBookPage(book: book),
      ),
    );
    if (result == true) {
      _loadBooks();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(book != null ? Icons.edit : Icons.add_circle, color: Colors.white),
              const SizedBox(width: 8),
              Text(book != null ? "อัปเดตสำเร็จ ✏️" : "เพิ่มหนังสือสำเร็จ 📚"),
            ],
          ),
          backgroundColor: Colors.green[600],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _openSettingPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsPage()),
    );
  }

  Future<void> _openAboutPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AboutPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6), Color(0xFF60A5FA)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.library_books, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            const Text(
              'Book Borrow App',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: Container(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: "ค้นหาหนังสือ, ผู้เขียน หรือหมวดหมู่...",
                  hintStyle: TextStyle(color: Colors.grey[400]),
                  prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Colors.grey),
                          onPressed: () {
                            searchQuery = "";
                            _applyFilter();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onChanged: (value) {
                  searchQuery = value;
                  _applyFilter();
                },
              ),
            ),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: PopupMenuButton<String>(
              onSelected: (value) {
                filter = value;
                _applyFilter();
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: "all",
                  child: Row(
                    children: [
                      Icon(Icons.list_alt, color: Colors.grey[600], size: 20),
                      const SizedBox(width: 8),
                      const Text("ทั้งหมด"),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: "available",
                  child: Row(
                    children: [
                      Icon(Icons.book_outlined, color: Colors.green[600], size: 20),
                      const SizedBox(width: 8),
                      const Text("ยังไม่ถูกยืม"),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: "isBorrowed",
                  child: Row(
                    children: [
                      Icon(Icons.book_online, color: Colors.red[600], size: 20),
                      const SizedBox(width: 8),
                      const Text("ถูกยืมแล้ว"),
                    ],
                  ),
                ),
              ],
              icon: const Icon(Icons.filter_list, color: Colors.white),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),

      // Drawer with enhanced styling
      drawer: Drawer(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.black.withOpacity(0.3), Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.library_books, color: Colors.white, size: 32),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'เมนูหลัก 📚',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'จัดการหนังสือของคุณ',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              _buildDrawerItem(Icons.home, 'หน้าหลัก', () {
                Navigator.pop(context);
              }),
              _buildDrawerItem(Icons.add_circle_outline, 'เพิ่มหนังสือ', () {
                Navigator.pop(context);
                _openAddEditPage();
              }),
              _buildDrawerItem(Icons.settings, 'ตั้งค่า', () {
                Navigator.pop(context);
                _openSettingPage();
              }),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                height: 1,
                color: Colors.white.withOpacity(0.3),
              ),
              _buildDrawerItem(Icons.info_outline, 'เกี่ยวกับ', () {
                Navigator.pop(context);
                _openAboutPage();
              }),
            ],
          ),
        ),
      ),

      body: FadeTransition(
        opacity: _fadeAnimation,
        child: filteredBooks.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF1E3A8A).withOpacity(0.1), Color(0xFF3B82F6).withOpacity(0.1)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.search_off,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "ไม่พบบันทึกที่ตรงกัน 🔎",
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "ลองค้นหาด้วยคำอื่นหรือเพิ่มหนังสือใหม่",
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredBooks.length,
                itemBuilder: (context, index) {
                  final book = filteredBooks[index];
                  final isOverdue = book['isBorrowed'] == 1 && 
                      book['dueDate'] != null && 
                      DateTime.parse(book['dueDate']).isBefore(DateTime.now());
                  
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white,
                          Colors.grey[50]!,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: book['isBorrowed'] == 0
                                ? [Colors.green[400]!, Colors.green[600]!]
                                : isOverdue
                                    ? [Colors.red[400]!, Colors.red[600]!]
                                    : [Colors.orange[400]!, Colors.orange[600]!],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          book['isBorrowed'] == 0 
                              ? Icons.book_outlined 
                              : Icons.book_online,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      title: Text(
                        book['title'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          _buildInfoRow(Icons.person, 'ผู้เขียน: ${book['author']}'),
                          _buildInfoRow(Icons.category, 'หมวดหมู่: ${book['category'] ?? '-'}'),
                          _buildInfoRow(Icons.calendar_today, 'ปี: ${book['publishedYear'] ?? '-'}'),
                          if (book['isBorrowed'] == 1) ...[
                            _buildInfoRow(
                              Icons.person_outline,
                              'ผู้ยืม: ${book['borrowerName'] ?? '-'}',
                              color: isOverdue ? Colors.red[600] : null,
                            ),
                            if (book['dueDate'] != null)
                              _buildInfoRow(
                                isOverdue ? Icons.warning : Icons.schedule,
                                isOverdue ? 'เกินกำหนด!' : 'กำหนดคืน: ${_formatDate(book['dueDate'])}',
                                color: isOverdue ? Colors.red[600] : Colors.orange[600],
                              ),
                          ],
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildActionButton(
                            icon: book['isBorrowed'] == 0 ? Icons.book_outlined : Icons.book_online,
                            color: book['isBorrowed'] == 0 ? Colors.green[600]! : Colors.red[600]!,
                            onPressed: () => _toggleBorrow(book['id'], book['isBorrowed']),
                            tooltip: book['isBorrowed'] == 0 ? 'ยืมหนังสือ' : 'คืนหนังสือ',
                          ),
                          const SizedBox(width: 8),
                          _buildActionButton(
                            icon: Icons.edit,
                            color: const Color(0xFF1E3A8A),
                            onPressed: () => _openAddEditPage(book: book),
                            tooltip: 'แก้ไข',
                          ),
                          const SizedBox(width: 8),
                          _buildActionButton(
                            icon: Icons.delete,
                            color: Colors.grey[600]!,
                            onPressed: () => _deleteBook(book['id']),
                            tooltip: 'ลบ',
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),

      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () => _openAddEditPage(),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color ?? Colors.grey[600]),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: color ?? Colors.grey[700],
                fontWeight: color != null ? FontWeight.w600 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
    required String tooltip,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: IconButton(
        icon: Icon(icon, color: color, size: 20),
        onPressed: onPressed,
        tooltip: tooltip,
        padding: const EdgeInsets.all(8),
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }
}