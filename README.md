# 🏭 Manufacturing Orders Manager

<div align="center">

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Odoo](https://img.shields.io/badge/Odoo-15-714B67?style=for-the-badge&logo=odoo&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)

A professional Flutter mobile application for managing manufacturing orders,
work orders, employees, and workcenters — fully integrated with **Odoo ERP** via JSON-RPC API.

</div>

---

## 📱 Screenshots

| Login | Departments | Manufacturing Orders | Work Order Detail |
|-------|-------------|----------------------|-------------------|
| 🔐 | 🏢 | 📋 | 🔧 |

---

## ✨ Features

- 🔐 **Secure Authentication** — Odoo JSON-RPC login with Remember Me support
- 🏢 **Department-Based Access** — CONFECTION, COUPE DIVERS, MENUISERIE, TAPISSERIE
- 📋 **Manufacturing Orders** — List, search, filter by priority (Urgent / Normal)
- 🔧 **Work Orders** — View and manage work orders per manufacturing order
- 👷 **Employee Management** — Filtered by department, availability status
- ⚙️ **Workcenter Management** — Filtered by department
- 🚨 **Urgent Order Highlighting** — Visual priority indicators (red border, badge)
- 🌍 **Multi-Language** — French 🇫🇷 and Arabic 🇸🇦
- 🔄 **Pull-to-Refresh** — Real-time data sync with Odoo
- 💾 **Persistent Session** — SharedPreferences for credentials & department

---

## 🏗️ Architecture

The project follows **MVC (Model-View-Controller)** pattern with Provider for state management.

