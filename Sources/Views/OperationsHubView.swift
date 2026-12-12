import SwiftUI

struct OperationsHubView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Công dân & Công cụ Rà soát") {
                    navLink("cong_dan", "Hồ sơ Công dân gốc", "person.3.fill", AppTheme.primary)
                    NavigationLink {
                        CitizenToolsView()
                    } label: {
                        Label("Rà soát tuổi, API Dân cư & Nhập Excel", systemImage: "person.badge.clock.fill")
                            .foregroundColor(AppTheme.info)
                    }
                    navLink("bien_dong_cu_tru", "Biến động cư trú thanh niên", "airplane.departure", .orange)
                    navLink("ho_gia_dinh", "Hộ gia đình & Nhân khẩu", "house.fill", AppTheme.primaryLight)
                }

                Section("Điều hành, Văn bản & Trực ban") {
                    navLink("lich_cong_tac", "Lịch công tác & Giao ban", "calendar", AppTheme.info)
                    navLink("van_ban_di_den", "Văn bản đến & đi", "doc.on.doc.fill", .indigo)
                    navLink("so_truc_ban", "Sổ trực ban địa bàn", "book.closed.fill", AppTheme.primary)
                    navLink("lich_truc_tuan_tra", "Lịch trực & Tuần tra", "figure.walk", .teal)
                    navLink("ke_hoach_tac_chien", "Kế hoạch SSCĐ & PTDS", "map.fill", .brown)
                    navLink("sinh_hoat_don_vi", "Sổ sinh hoạt Thôn đội", "person.2.wave.2.fill", .purple)
                }

                Section("Địa bàn, DBĐV & Chính sách") {
                    navLink("dbdv_phuong_tien", "Phương tiện kỹ thuật DBĐV", "car.2.fill", .blue)
                    navLink("giao_duc_qp_an", "Tuyên truyền GDQP-AN", "megaphone.fill", .orange)
                    navLink("phan_anh_an_ninh", "Tình hình ANTT & Thiên tai", "exclamationmark.shield.fill", AppTheme.danger)
                    navLink("bien_ban_hop_thon", "Biên bản họp xét duyệt thôn", "doc.plaintext.fill", .gray)
                    navLink("chinh_sach_tham_hoi", "Chính sách & Thăm hỏi", "gift.fill", AppTheme.gold)
                }

                Section("Tài liệu & Báo cáo chuẩn VN") {
                    NavigationLink {
                        DocumentsView()
                    } label: {
                        Label("Kho tài liệu số hóa", systemImage: "folder.fill")
                            .foregroundColor(AppTheme.primary)
                    }
                    NavigationLink {
                        ReportsView()
                    } label: {
                        Label("Báo cáo & Xuất Excel chuẩn VN", systemImage: "chart.bar.doc.horizontal.fill")
                            .foregroundColor(AppTheme.info)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Nghiệp vụ")
        }
    }

    private func navLink(_ tableId: String, _ title: String, _ icon: String, _ color: Color) -> some View {
        NavigationLink {
            DynamicTableView(tableId: tableId)
        } label: {
            Label {
                Text(title)
            } icon: {
                Image(systemName: icon)
                    .foregroundColor(color)
            }
        }
    }
}
