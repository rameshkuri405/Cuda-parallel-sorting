
import csv
import math

# Read benchmark results
with open("results.csv", "r") as file:
    reader = csv.DictReader(file)
    rows = list(reader)

sizes = [int(r["Array Size"]) for r in rows]
bitonic = [float(r["Bitonic GPU (ms)"]) for r in rows]
thrust = [float(r["Thrust GPU (ms)"]) for r in rows]
cpu = [float(r["CPU Sort (ms)"]) for r in rows]

# SVG graph dimensions
width, height = 1200, 700
left, right = 110, 50
top, bottom = 80, 120

plot_width = width - left - right
plot_height = height - top - bottom

max_time = max(cpu)
min_time = min(thrust)

# Logarithmic Y-axis
def x_pos(i):
    return left + i * plot_width / (len(sizes) - 1)

def y_pos(value):
    return top + (math.log(max_time) - math.log(value)) / (
        math.log(max_time) - math.log(min_time)
    ) * plot_height

svg = [
    f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}">',
    '<rect width="100%" height="100%" fill="white"/>',
    '<text x="600" y="35" text-anchor="middle" font-size="25">GPU Parallel Sorting Performance</text>',
    f'<line x1="{left}" y1="{top}" x2="{left}" y2="{height-bottom}" stroke="black"/>',
    f'<line x1="{left}" y1="{height-bottom}" x2="{width-right}" y2="{height-bottom}" stroke="black"/>'
]

# Y-axis grid and labels
for value in [1, 10, 100, 1000, 3000]:
    if min_time <= value <= max_time:
        y = y_pos(value)
        svg.append(f'<line x1="{left}" y1="{y:.1f}" x2="{width-right}" y2="{y:.1f}" stroke="lightgray"/>')
        svg.append(f'<text x="{left-15}" y="{y+5:.1f}" text-anchor="end" font-size="14">{value}</text>')

# Plot each algorithm
series = [
    ("Bitonic GPU", bitonic, "blue"),
    ("Thrust GPU", thrust, "green"),
    ("CPU Sort", cpu, "red")
]

for name, values, color in series:
    points = " ".join(
        f"{x_pos(i):.1f},{y_pos(v):.1f}"
        for i, v in enumerate(values)
    )
    svg.append(f'<polyline points="{points}" fill="none" stroke="{color}" stroke-width="3"/>')

    for i, value in enumerate(values):
        svg.append(f'<circle cx="{x_pos(i):.1f}" cy="{y_pos(value):.1f}" r="5" fill="{color}"/>')

# X-axis labels
for i, size in enumerate(sizes):
    svg.append(
        f'<text x="{x_pos(i):.1f}" y="{height-bottom+25}" '
        f'text-anchor="middle" font-size="13">{size:,}</text>'
    )

svg.append(f'<text x="600" y="{height-25}" text-anchor="middle" font-size="17">Array Size</text>')
svg.append(f'<text x="25" y="350" transform="rotate(-90 25 350)" text-anchor="middle" font-size="17">Execution Time (ms, logarithmic scale)</text>')

# Legend
for i, (name, values, color) in enumerate(series):
    x = 390 + i * 160
    svg.append(f'<line x1="{x}" y1="65" x2="{x+25}" y2="65" stroke="{color}" stroke-width="3"/>')
    svg.append(f'<text x="{x+32}" y="70" font-size="14">{name}</text>')

svg.append('</svg>')

with open("sorting_performance.svg", "w") as file:
    file.write("\n".join(svg))

print("Graph created successfully!")
print("Saved as sorting_performance.svg")
