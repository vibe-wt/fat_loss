# 🧮 ALGORITHM — 代谢模型与体重预测算法

## 核心思想

人体体重变化的本质是 **能量平衡（Energy Balance）**。

- 摄入 > 消耗 → 体重增加
- 摄入 < 消耗 → 体重减少
- 摄入 = 消耗 → 体重维持

但人体代谢不是线性的——随着体重下降，BMR 会降低（代谢适应），因此需要**逐日动态模拟**。

---

## 1. 能量平衡公式

```
EnergyGap = Intake − TotalExpenditure
```

| 参数 | 说明 | 单位 |
|------|------|------|
| `Intake` | 每日总热量摄入 | kcal |
| `TotalExpenditure` | 每日总能量消耗（TDEE） | kcal |
| `EnergyGap` | 能量差（正 = 盈余，负 = 缺口） | kcal |

---

## 2. 体重变化公式

```
ΔWeight = EnergyGap / 7700
```

> **依据**：每 1 kg 体脂约含 7700 kcal 能量（来源：Hall et al., Lancet 2011）。

| 参数 | 说明 | 单位 |
|------|------|------|
| `ΔWeight` | 每日体重变化量 | kg |
| `EnergyGap` | 当日能量差 | kcal |
| `7700` | 每 kg 体脂对应的能量密度 | kcal/kg |

**注意**：这是简化模型。实际体重变化还受水分、糖原、肌肉等影响。高级版本可区分脂肪与瘦体重变化。

---

## 3. 基础代谢率（BMR）

采用 **Katch-McArdle 公式**（适用于已知体脂率的用户）：

```
BMR = 370 + 21.6 × FFM
```

其中：

```
FFM = Weight × (1 − BodyFatPercentage / 100)
```

| 参数 | 说明 | 单位 |
|------|------|------|
| `BMR` | 基础代谢率 | kcal/day |
| `FFM` | 去脂体重（Fat-Free Mass） | kg |
| `Weight` | 当前体重 | kg |
| `BodyFatPercentage` | 体脂率 | % |

**备选公式**（用户未提供体脂率时，使用 Mifflin-St Jeor 公式）：

```
男性: BMR = 10 × Weight + 6.25 × Height − 5 × Age − 161 + 5
女性: BMR = 10 × Weight + 6.25 × Height − 5 × Age − 161
```

---

## 4. 总能量消耗（TDEE）

```
TDEE = BMR + TEF + NEAT + ExerciseCalories
```

| 成分 | 说明 | 估算方式 |
|------|------|----------|
| `BMR` | 基础代谢率 | 公式计算（见上） |
| `TEF` | 食物热效应（Thermic Effect of Food） | ≈ Intake × 0.10（摄入量的 10%） |
| `NEAT` | 非运动性活动产热 | 根据活动等级系数，200–800 kcal |
| `ExerciseCalories` | 主动运动消耗 | 用户输入或 HealthKit 数据 |

### 活动等级系数（用于估算 NEAT）

| 等级 | 描述 | 系数 |
|------|------|------|
| 久坐 | 办公室工作，几乎不运动 | 1.2 |
| 轻度活动 | 每周运动 1-3 次 | 1.375 |
| 中度活动 | 每周运动 3-5 次 | 1.55 |
| 高度活动 | 每周运动 6-7 次 | 1.725 |
| 极高活动 | 高强度训练 + 体力劳动 | 1.9 |

> 使用活动等级时：`TDEE = BMR × ActivityFactor`（已包含 TEF + NEAT）

---

## 5. 运动消耗估算

```
ExerciseCalories = MET × Weight × Duration / 60
```

| 参数 | 说明 | 单位 |
|------|------|------|
| `MET` | 代谢当量（Metabolic Equivalent） | — |
| `Weight` | 体重 | kg |
| `Duration` | 运动时长 | 分钟 |

### 常见运动 MET 值

| 运动类型 | MET 值 |
|----------|--------|
| 快走（5.6 km/h） | 3.5 |
| 慢跑（8 km/h） | 8.0 |
| 跑步（10 km/h） | 10.0 |
| 骑行（中等强度） | 6.8 |
| 力量训练 | 6.0 |
| 游泳（中等强度） | 7.0 |
| HIIT | 8.0–12.0 |

> MET 数据来源：Compendium of Physical Activities（Ainsworth et al., 2011）

---

## 6. 每日模拟算法（伪代码）

```typescript
function predictWeight(
  currentWeight: number,
  bodyFatPct: number,
  dailyIntake: number,
  dailyExercise: number,
  days: number
): WeightPrediction[] {
  const predictions: WeightPrediction[] = [];
  let weight = currentWeight;
  let fatPct = bodyFatPct;

  for (let day = 1; day <= days; day++) {
    // Step 1: 计算去脂体重
    const ffm = weight * (1 - fatPct / 100);

    // Step 2: 计算当日 BMR（随体重动态更新）
    const bmr = 370 + 21.6 * ffm;

    // Step 3: 计算总能量消耗
    const tef = dailyIntake * 0.10;
    const neat = 300; // 可根据活动等级调整
    const tdee = bmr + tef + neat + dailyExercise;

    // Step 4: 计算能量差
    const energyGap = dailyIntake - tdee;

    // Step 5: 更新体重
    const deltaWeight = energyGap / 7700;
    weight += deltaWeight;

    // Step 6: 更新体脂率（简化：假设变化全部来自脂肪）
    const fatMass = weight * (fatPct / 100) + deltaWeight;
    fatPct = (fatMass / weight) * 100;

    // Step 7: 记录预测
    predictions.push({
      day,
      weight: Math.round(weight * 100) / 100,
      bodyFatPct: Math.round(fatPct * 100) / 100,
      bmr: Math.round(bmr),
      tdee: Math.round(tdee),
      energyGap: Math.round(energyGap),
    });
  }

  return predictions;
}
```

---

## 7. 模型局限性与改进方向

| 局限性 | 影响 | 改进方向 |
|--------|------|----------|
| 假设体重变化全部来自脂肪 | 低估初期水分 / 糖原变化 | 引入 Hall 2-compartment 模型 |
| BMR 线性近似 | 未考虑代谢适应 | 增加代谢适应系数（-5%~-15%） |
| 未区分宏量营养素影响 | 高蛋白饮食的 TEF 更高 | TEF 按蛋白质/脂肪/碳水分别计算 |
| NEAT 为固定值 | 实际 NEAT 随热量缺口下降 | 引入 NEAT 动态调整模型 |
| 未考虑激素因素 | 皮质醇、胰岛素等影响体重 | 作为 V2+ 研究方向 |

---

## 参考文献

1. Hall KD, et al. *Quantification of the effect of energy imbalance on bodyweight.* Lancet. 2011.
2. Katch, McArdle. *Prediction of body density from simple anthropometric measurements.* 1996.
3. Mifflin MD, et al. *A new predictive equation for resting energy expenditure.* Am J Clin Nutr. 1990.
4. Ainsworth BE, et al. *Compendium of Physical Activities.* Med Sci Sports Exerc. 2011.