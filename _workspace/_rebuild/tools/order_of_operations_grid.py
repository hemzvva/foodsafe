# Working tool (not shipped in the kit). Usage: python3 -I _rebuild/tools/order_of_operations_grid.py FoodSafe-Build-Kit/tools  (four orders of scale, divide and factor in 38-digit decimals against the exact written amount)
import sys, itertools
from decimal import Decimal as D, Context, ROUND_HALF_UP
from fractions import Fraction as F
sys.path.insert(0, sys.argv[1])
import rules_reference as R
ctx = Context(prec=38, rounding=ROUND_HALF_UP)
amounts = ["0.25","0.5","1","1.5","2","2.5","3","3.25","5","7.5","10","12.5","20","30","45","100","150","200","250","300","400","450","500","750","1000"]
bases = range(1, 9); servings = range(1, 13)
factors = [(None, None), ("0.5", "g"), ("15", "ml"), ("0.25", "g"), ("2.5", "ml"), ("0.1", "ml"), ("1.5", "g"), ("4.5", "ml"), ("7.5", "g"), ("0.75", "g"), ("0.05", "ml")]
orders = {
 "multiply-first divide-last (B-04/B-10)": lambda x,s,b,p: ctx.divide(ctx.multiply(ctx.multiply(x, D(s)), p), D(b)),
 "scale, then factor":                     lambda x,s,b,p: ctx.multiply(ctx.divide(ctx.multiply(x, D(s)), D(b)), p),
 "divide first":                           lambda x,s,b,p: ctx.multiply(ctx.multiply(ctx.divide(x, D(b)), D(s)), p),
 "factor first":                           lambda x,s,b,p: ctx.divide(ctx.multiply(ctx.multiply(x, p), D(s)), D(b)),
}
diff = {k: 0 for k in orders}; total = 0; first = {}
for a, b, s, (per, unit) in itertools.product(amounts, bases, servings, factors):
    exact = F(a) * s / b * (F(per) if per else 1)
    u = unit or "g"
    want = R.amount_text(exact, u)
    total += 1
    for k, f in orders.items():
        got = f(D(a), s, b, D(per) if per else D(1))
        txt = R.amount_text(F(got), u)
        if txt != want:
            diff[k] += 1
            first.setdefault(k, (a, b, s, per, u, want, txt))
print("combinations", total, "(each compared in 4 orders:", total*4, "written texts)")
for k in orders: print("%-42s differs from the exact text in %d" % (k, diff[k]), first.get(k, ""))
