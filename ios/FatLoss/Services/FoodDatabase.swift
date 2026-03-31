import Foundation

/// 食物数据库 — 内置常见中国食物营养数据
struct FoodItem: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let category: FoodCategory
    let calories: Double     // 每 100g 热量 (kcal)
    let protein: Double      // 每 100g 蛋白质 (g)
    let fat: Double          // 每 100g 脂肪 (g)
    let carbs: Double        // 每 100g 碳水化合物 (g)
    let servingSize: Double  // 常用份量 (g)
    let servingName: String  // 份量描述

    /// 按常用份量的热量
    var servingCalories: Double { calories * servingSize / 100 }
    var servingProtein: Double { protein * servingSize / 100 }
    var servingFat: Double { fat * servingSize / 100 }
    var servingCarbs: Double { carbs * servingSize / 100 }
}

enum FoodCategory: String, CaseIterable, Identifiable {
    case staple = "主食"
    case meat = "肉蛋"
    case vegetable = "蔬菜"
    case fruit = "水果"
    case dairy = "奶制品"
    case snack = "零食饮料"
    case soup = "汤粥"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .staple: return "🍚"
        case .meat: return "🥩"
        case .vegetable: return "🥬"
        case .fruit: return "🍎"
        case .dairy: return "🥛"
        case .snack: return "🍪"
        case .soup: return "🍲"
        }
    }

    var color: String {
        switch self {
        case .staple: return "FDCB6E"
        case .meat: return "E17055"
        case .vegetable: return "00B894"
        case .fruit: return "FD79A8"
        case .dairy: return "74B9FF"
        case .snack: return "A29BFE"
        case .soup: return "00CEC9"
        }
    }
}

// MARK: - Food Database

class FoodDatabase {
    static let shared = FoodDatabase()

    let foods: [FoodItem] = [
        // MARK: - 主食
        FoodItem(name: "白米饭", category: .staple, calories: 116, protein: 2.6, fat: 0.3, carbs: 25.9, servingSize: 200, servingName: "一碗"),
        FoodItem(name: "糙米饭", category: .staple, calories: 111, protein: 2.6, fat: 0.9, carbs: 22.8, servingSize: 200, servingName: "一碗"),
        FoodItem(name: "馒头", category: .staple, calories: 221, protein: 7.0, fat: 1.1, carbs: 44.2, servingSize: 100, servingName: "一个"),
        FoodItem(name: "面条(熟)", category: .staple, calories: 110, protein: 3.4, fat: 0.3, carbs: 24.3, servingSize: 250, servingName: "一碗"),
        FoodItem(name: "意面(熟)", category: .staple, calories: 131, protein: 5.3, fat: 1.1, carbs: 25.0, servingSize: 200, servingName: "一份"),
        FoodItem(name: "全麦面包", category: .staple, calories: 246, protein: 10.0, fat: 3.5, carbs: 43.0, servingSize: 60, servingName: "两片"),
        FoodItem(name: "吐司白面包", category: .staple, calories: 265, protein: 8.8, fat: 3.3, carbs: 49.0, servingSize: 50, servingName: "一片"),
        FoodItem(name: "红薯", category: .staple, calories: 86, protein: 1.6, fat: 0.1, carbs: 20.1, servingSize: 200, servingName: "一个中等"),
        FoodItem(name: "土豆", category: .staple, calories: 77, protein: 2.0, fat: 0.1, carbs: 17.0, servingSize: 200, servingName: "一个"),
        FoodItem(name: "玉米", category: .staple, calories: 112, protein: 4.0, fat: 1.2, carbs: 22.8, servingSize: 200, servingName: "一根"),
        FoodItem(name: "燕麦片", category: .staple, calories: 377, protein: 13.5, fat: 6.7, carbs: 66.9, servingSize: 40, servingName: "一份"),
        FoodItem(name: "紫薯", category: .staple, calories: 82, protein: 1.6, fat: 0.2, carbs: 18.7, servingSize: 150, servingName: "一个"),

        // MARK: - 肉蛋
        FoodItem(name: "鸡胸肉", category: .meat, calories: 133, protein: 31.4, fat: 1.2, carbs: 0, servingSize: 150, servingName: "一块"),
        FoodItem(name: "鸡腿(去皮)", category: .meat, calories: 158, protein: 19.7, fat: 8.4, carbs: 0, servingSize: 120, servingName: "一个"),
        FoodItem(name: "鸡蛋(煮)", category: .meat, calories: 144, protein: 13.3, fat: 8.8, carbs: 2.8, servingSize: 60, servingName: "一个"),
        FoodItem(name: "鸡蛋(煎)", category: .meat, calories: 209, protein: 13.0, fat: 15.0, carbs: 1.5, servingSize: 60, servingName: "一个"),
        FoodItem(name: "牛肉(瘦)", category: .meat, calories: 106, protein: 20.2, fat: 2.3, carbs: 1.2, servingSize: 100, servingName: "一份"),
        FoodItem(name: "牛排(瘦)", category: .meat, calories: 135, protein: 22.0, fat: 5.0, carbs: 0.0, servingSize: 150, servingName: "一块"),
        FoodItem(name: "猪里脊", category: .meat, calories: 155, protein: 20.2, fat: 7.9, carbs: 0.7, servingSize: 100, servingName: "一份"),
        FoodItem(name: "猪五花肉", category: .meat, calories: 518, protein: 9.3, fat: 53.0, carbs: 0, servingSize: 100, servingName: "一份"),
        FoodItem(name: "三文鱼", category: .meat, calories: 139, protein: 21.1, fat: 5.6, carbs: 0, servingSize: 120, servingName: "一片"),
        FoodItem(name: "龙利鱼", category: .meat, calories: 88, protein: 14.5, fat: 3.2, carbs: 0, servingSize: 150, servingName: "一片"),
        FoodItem(name: "虾仁", category: .meat, calories: 48, protein: 10.4, fat: 0.3, carbs: 0.1, servingSize: 100, servingName: "一份"),
        FoodItem(name: "豆腐", category: .meat, calories: 73, protein: 8.1, fat: 3.7, carbs: 2.8, servingSize: 150, servingName: "一块"),
        FoodItem(name: "千页豆腐", category: .meat, calories: 150, protein: 12.0, fat: 9.0, carbs: 5.0, servingSize: 100, servingName: "一份"),

        // MARK: - 蔬菜
        FoodItem(name: "西兰花", category: .vegetable, calories: 34, protein: 4.1, fat: 0.6, carbs: 4.3, servingSize: 150, servingName: "一份"),
        FoodItem(name: "花菜", category: .vegetable, calories: 25, protein: 2.0, fat: 0.2, carbs: 5.0, servingSize: 150, servingName: "一份"),
        FoodItem(name: "菠菜", category: .vegetable, calories: 24, protein: 2.6, fat: 0.3, carbs: 3.6, servingSize: 150, servingName: "一份"),
        FoodItem(name: "番茄", category: .vegetable, calories: 15, protein: 0.9, fat: 0.2, carbs: 3.3, servingSize: 150, servingName: "一个"),
        FoodItem(name: "黄瓜", category: .vegetable, calories: 15, protein: 0.7, fat: 0.1, carbs: 2.9, servingSize: 200, servingName: "一根"),
        FoodItem(name: "生菜", category: .vegetable, calories: 13, protein: 1.3, fat: 0.3, carbs: 1.9, servingSize: 100, servingName: "一份"),
        FoodItem(name: "胡萝卜", category: .vegetable, calories: 32, protein: 1.0, fat: 0.2, carbs: 7.7, servingSize: 150, servingName: "一根"),
        FoodItem(name: "芹菜", category: .vegetable, calories: 12, protein: 0.8, fat: 0.1, carbs: 2.2, servingSize: 120, servingName: "一份"),
        FoodItem(name: "大白菜", category: .vegetable, calories: 18, protein: 1.5, fat: 0.1, carbs: 3.2, servingSize: 200, servingName: "一份"),
        FoodItem(name: "蘑菇", category: .vegetable, calories: 22, protein: 3.1, fat: 0.3, carbs: 3.3, servingSize: 100, servingName: "一份"),
        FoodItem(name: "金针菇", category: .vegetable, calories: 26, protein: 2.7, fat: 0.2, carbs: 4.0, servingSize: 100, servingName: "一份"),
        FoodItem(name: "洋葱", category: .vegetable, calories: 40, protein: 1.1, fat: 0.1, carbs: 9.3, servingSize: 100, servingName: "半个"),

        // MARK: - 水果
        FoodItem(name: "苹果", category: .fruit, calories: 53, protein: 0.2, fat: 0.1, carbs: 13.5, servingSize: 200, servingName: "一个"),
        FoodItem(name: "香蕉", category: .fruit, calories: 93, protein: 1.4, fat: 0.2, carbs: 22.0, servingSize: 120, servingName: "一根"),
        FoodItem(name: "橙子", category: .fruit, calories: 48, protein: 0.8, fat: 0.2, carbs: 11.1, servingSize: 200, servingName: "一个"),
        FoodItem(name: "葡萄", category: .fruit, calories: 43, protein: 0.5, fat: 0.2, carbs: 10.3, servingSize: 150, servingName: "一串"),
        FoodItem(name: "草莓", category: .fruit, calories: 30, protein: 1.0, fat: 0.2, carbs: 6.2, servingSize: 150, servingName: "一份"),
        FoodItem(name: "蓝莓", category: .fruit, calories: 57, protein: 0.7, fat: 0.3, carbs: 14.5, servingSize: 100, servingName: "一份"),
        FoodItem(name: "猕猴桃", category: .fruit, calories: 56, protein: 0.8, fat: 0.6, carbs: 11.9, servingSize: 100, servingName: "一个"),

        // MARK: - 奶制品
        FoodItem(name: "纯牛奶", category: .dairy, calories: 54, protein: 3.0, fat: 3.2, carbs: 3.4, servingSize: 250, servingName: "一杯"),
        FoodItem(name: "酸奶(无糖)", category: .dairy, calories: 57, protein: 3.1, fat: 2.7, carbs: 4.9, servingSize: 200, servingName: "一杯"),
        FoodItem(name: "脱脂牛奶", category: .dairy, calories: 33, protein: 3.3, fat: 0.1, carbs: 4.9, servingSize: 250, servingName: "一杯"),
        FoodItem(name: "奶酪", category: .dairy, calories: 328, protein: 20.0, fat: 26.0, carbs: 3.5, servingSize: 30, servingName: "一片"),

        // MARK: - 零食饮料
        FoodItem(name: "坚果混合", category: .snack, calories: 607, protein: 17.0, fat: 54.0, carbs: 18.0, servingSize: 30, servingName: "一小把"),
        FoodItem(name: "黑巧克力(85%)", category: .snack, calories: 580, protein: 10.0, fat: 46.0, carbs: 24.0, servingSize: 20, servingName: "两小块"),
        FoodItem(name: "牛奶巧克力", category: .snack, calories: 535, protein: 8.0, fat: 30.0, carbs: 59.0, servingSize: 50, servingName: "一条"),
        FoodItem(name: "蛋白棒", category: .snack, calories: 350, protein: 30.0, fat: 10.0, carbs: 35.0, servingSize: 60, servingName: "一根"),
        FoodItem(name: "薯片", category: .snack, calories: 536, protein: 5.0, fat: 34.0, carbs: 53.0, servingSize: 50, servingName: "一包"),
        FoodItem(name: "无糖可乐", category: .snack, calories: 0, protein: 0, fat: 0, carbs: 0, servingSize: 330, servingName: "一罐"),
        FoodItem(name: "美式咖啡", category: .snack, calories: 2, protein: 0.3, fat: 0, carbs: 0, servingSize: 350, servingName: "一杯"),
        FoodItem(name: "拿铁咖啡(无糖)", category: .snack, calories: 50, protein: 3.5, fat: 2.0, carbs: 4.5, servingSize: 350, servingName: "一杯"),
        FoodItem(name: "可乐", category: .snack, calories: 42, protein: 0, fat: 0, carbs: 10.6, servingSize: 330, servingName: "一罐"),
        FoodItem(name: "橙汁(鲜榨)", category: .snack, calories: 45, protein: 0.7, fat: 0.2, carbs: 10.4, servingSize: 250, servingName: "一杯"),
        FoodItem(name: "奶茶(全糖)", category: .snack, calories: 85, protein: 1.0, fat: 3.0, carbs: 13.0, servingSize: 500, servingName: "一杯"),
        FoodItem(name: "无糖绿茶", category: .snack, calories: 0, protein: 0, fat: 0, carbs: 0, servingSize: 500, servingName: "一瓶"),

        // MARK: - 汤粥
        FoodItem(name: "白粥", category: .soup, calories: 30, protein: 0.7, fat: 0.1, carbs: 6.4, servingSize: 300, servingName: "一碗"),
        FoodItem(name: "小米粥", category: .soup, calories: 46, protein: 1.4, fat: 0.7, carbs: 8.4, servingSize: 300, servingName: "一碗"),
        FoodItem(name: "紫菜蛋花汤", category: .soup, calories: 15, protein: 1.5, fat: 0.6, carbs: 1.0, servingSize: 250, servingName: "一碗"),
        FoodItem(name: "番茄蛋汤", category: .soup, calories: 22, protein: 1.8, fat: 1.0, carbs: 1.8, servingSize: 250, servingName: "一碗"),
    ]

    /// 按分类获取食物
    func foods(in category: FoodCategory) -> [FoodItem] {
        foods.filter { $0.category == category }
    }

    /// 搜索食物
    func search(_ query: String) -> [FoodItem] {
        guard !query.isEmpty else { return foods }
        return foods.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    /// 获取所有分类（按食物数量排序）
    var categories: [FoodCategory] {
        FoodCategory.allCases
    }
}
