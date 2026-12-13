import CoreGraphics
import Foundation
import ImageIO

// Render for 1x, Retina, and the app preview in the same logical coordinate space.
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let navy = 0x22304A
let ink = 0x15223C
let white = 0xffffff
let blue = 0x6696D3
let pi = Double.pi
func col(_ hex: Int, _ a: Double = 1) -> CGColor {
  CGColor(
    colorSpace: space,
    components: [
      Double((hex >> 16) & 255) / 255, Double((hex >> 8) & 255) / 255, Double(hex & 255) / 255, a,
    ])!
}
func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
struct Paint {
  let g: CGContext
  func dot(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ c: Int, _ opacity: Double = 1) {
    g.setFillColor(col(c, opacity))
    g.fillEllipse(in: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
  }
  func pill(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: Int) {
    g.setFillColor(col(c))
    let r = min(w / 2, h / 2)
    g.addPath(
      CGPath(
        roundedRect: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h), cornerWidth: r,
        cornerHeight: r, transform: nil))
    g.fillPath()
  }
  func line(_ pts: [CGPoint], _ width: Double, _ hue: Int, _ opacity: Double = 1) {
    g.setLineJoin(.round)
    g.setLineCap(.round)
    g.setStrokeColor(col(hue, opacity))
    g.setLineWidth(width)
    g.addLines(between: pts)
    g.strokePath()
  }
  func trace(_ path: CGPath, _ width: Double, _ hue: Int) {
    g.setLineJoin(.round)
    g.setLineCap(.round)
    g.setStrokeColor(col(hue))
    g.setLineWidth(width)
    g.addPath(path)
    g.strokePath()
  }
  func shade(_ p: CGPath, _ fill: Int, _ border: Int, _ stroke: Double) {
    g.setLineCap(.round)
    g.setLineJoin(.round)
    g.setLineWidth(stroke)
    g.setStrokeColor(col(border))
    g.setFillColor(col(fill))
    g.addPath(p)
    g.drawPath(using: .fillStroke)
  }
  func mainMark(_ role: String, _ t: Double) {
    g.saveGState()
    defer { g.restoreGState() }
    switch role {
    case "Arrow", "Help", "AppStarting":
      let p = CGMutablePath()
      p.move(to: pt(1.62, 3.47))
      p.addCurve(to: pt(4.65, 2.19), control1: pt(1.61, 1.79), control2: pt(3.46, 1.04))
      p.addLine(to: pt(13.58, 10.92))
      p.addCurve(to: pt(12.57, 14.00), control1: pt(14.72, 12.03), control2: pt(14.11, 13.84))
      p.addCurve(to: pt(4.79, 17.60), control1: pt(9.53, 14.26), control2: pt(7.10, 15.41))
      p.addCurve(to: pt(1.62, 16.3), control1: pt(3.55, 18.77), control2: pt(1.62, 18.05))
      p.closeSubpath()
      g.saveGState()
      g.setShadow(offset: CGSize(width: 0, height: -0.54), blur: 1.3, color: col(0x11213D, 0.28))
      shade(p, white, 0x17191E, 1.27)
      g.restoreGState()
      if role == "Help" {
        let q = CGMutablePath()
        q.move(to: pt(14.6, 4.4))
        q.addCurve(to: pt(18.7, 4.55), control1: pt(14.8, 1.4), control2: pt(18.9, 1.8))
        q.addCurve(to: pt(16.5, 7.7), control1: pt(18.6, 6.3), control2: pt(16.5, 5.8))
        trace(q, 3.1, white)
        trace(q, 1.6, ink)
        dot(16.5, 10, 1.35, 1.35, white)
        dot(16.5, 10, 0.83, 0.83, ink)
      } else if role == "AppStarting" {
        for i in 0..<8 {
          let a = Double(i) * pi / 4
          let u = 0.6 + 0.4 * cos(a - t * 2 * pi)
          let x = 18.4 + cos(a) * 3.2
          let y = 6.5 + sin(a) * 3.2
          dot(x, y, 1.1, 1.1, white)
          dot(x, y, 0.95, 0.95, 0x336FC6, u)
        }
      }
    case "IBeam":
      for (w, c) in [(3.1, white), (1.44, ink)] {
        line([pt(9, 2.6), pt(9, 15.4)], w, c)
        for (y, s) in [(2.0, 1.0), (16.0, -1.0)] {
          let p = CGMutablePath()
          p.move(to: pt(5.7, y))
          p.addQuadCurve(to: pt(9, y + 1.05 * s), control: pt(8.2, y - 0.18 * s))
          p.addQuadCurve(to: pt(12.3, y), control: pt(9.8, y - 0.18 * s))
          trace(p, w, c)
        }
      }
    case "Hand":
      let p = CGMutablePath()
      p.move(to: pt(7, 17))
      p.addLine(to: pt(2.3, 11.1))
      p.addCurve(to: pt(4.2, 9.2), control1: pt(1.2, 9.4), control2: pt(2.8, 8.2))
      p.addLine(to: pt(6.6, 11.1))
      p.addLine(to: pt(6.6, 3.6))
      p.addCurve(to: pt(9.45, 3.6), control1: pt(6.65, 1.55), control2: pt(9.45, 1.55))
      p.addLine(to: pt(9.45, 8.5))
      p.addLine(to: pt(9.45, 7))
      p.addCurve(to: pt(12.05, 7), control1: pt(9.75, 5.8), control2: pt(12, 5.8))
      p.addLine(to: pt(12.05, 8.9))
      p.addLine(to: pt(12.05, 7.75))
      p.addCurve(to: pt(14.75, 7.9), control1: pt(12.55, 6.5), control2: pt(14.65, 6.7))
      p.addLine(to: pt(14.75, 9.5))
      p.addLine(to: pt(14.75, 8.7))
      p.addCurve(to: pt(17.1, 9.6), control1: pt(15.85, 7.75), control2: pt(17.1, 8.4))
      p.addQuadCurve(to: pt(15.5, 17), control: pt(17.25, 13.75))
      p.closeSubpath()
      shade(p, white, navy, 1.24)
    case "No":
      let p = CGPath(ellipseIn: CGRect(x: 2.6, y: 2.6, width: 12.8, height: 12.8), transform: nil)
      for (w, c) in [(3.7, white), (2.05, 0xB73951)] {
        trace(p, w, c)
        line([pt(4.5, 4.5), pt(13.5, 13.5)], w, c)
      }
    case "Crosshair", "SizeWE", "SizeNS", "SizeNWSE", "SizeNESW", "SizeAll":
      g.translateBy(x: 9, y: 9)
      if role == "SizeNS" { g.rotate(by: pi / 2) }
      if role == "SizeNWSE" { g.rotate(by: pi / 4) }
      if role == "SizeNESW" { g.rotate(by: -pi / 4) }
      let cross = (role == "Crosshair")
      let arms = (role == "SizeAll" || cross) ? 2 : 1
      for (w, c) in [(3.05, white), (1.4, ink)] {
        for _ in 0..<arms {
          line([pt(-7, 0), pt(7, 0)], w, c)
          if !cross {
            for k in [-1.0, 1.0] {
              let delta = arms == 1 ? 3.0 : 2.1
              line([pt(k * (7 - delta), -delta), pt(k * 7, 0), pt(k * (7 - delta), delta)], w, c)
            }
          }
          if arms > 1 { g.rotate(by: pi / 2) }
        }
      }
    default: break
    }
  }
}
// Six-lobed silhouette sampled as a radial distance field.
// Positions use a local 270-unit space; the arrow always stays on the same point.
func sixPetals() -> CGPath {
  let p = CGMutablePath()
  p.move(to: pt(216, 70))
  func bend(_ x: Double, _ y: Double, _ ax: Double, _ ay: Double, _ bx: Double, _ by: Double) {
    p.addCurve(to: pt(x, y), control1: pt(ax, ay), control2: pt(bx, by))
  }
  bend(160, 48, 207, 70, 196, 46)
  bend(104, 96, 131, 50, 112, 68)
  bend(94, 105, 102, 102, 100, 103)
  bend(50, 166, 67, 113, 49, 134)
  bend(70, 210, 51, 188, 60, 198)
  bend(72, 224, 74, 215, 73, 217)
  bend(121, 298, 65, 266, 85, 292)
  bend(153, 296, 132, 300, 141, 297)
  bend(165, 302, 158, 296, 160, 299)
  bend(261, 280, 195, 332, 245, 317)
  bend(277, 262, 266, 265, 265, 266)
  bend(320, 202, 304, 253, 321, 231)
  bend(301, 158, 319, 182, 313, 171)
  bend(298, 143, 297, 154, 297, 150)
  bend(241, 68, 308, 101, 280, 68)
  bend(216, 70, 228, 67, 223, 70)
  p.closeSubpath()
  return p
}
func radii() -> [Double] {
  let p = sixPetals()
  return (0..<4096).map { i -> Double in
    let a = 2 * pi * Double(i) / 4096
    let u = cos(a)
    let v = sin(a)
    var lo = 80.0
    var hi = 153.0
    for _ in 0..<13 {
      let r = (lo + hi) * 0.5
      if p.contains(pt(185 + u * r, 183 + v * r)) { lo = r } else { hi = r }
    }
    return (lo + hi) * 0.5
  }
}
let contour = radii()
func clamp(_ v: Double) -> Double { min(1, max(0, v)) }
func squared(_ v: Double) -> Double { v * v }
func gaussian(_ v: Double) -> Double { exp(-v * v) }
struct Pose {
  var a = 0.0, dx = 0.0, dy = 0.0, ex = 0.0, ey = 0.0, width = 1.0, height = 1.0, blink = 1.0,
    eyeSize = 1.0, smile = false, sleep = false
  init(_ kind: String, _ t: Double) {
    let s = sin(2 * pi * t)
    let c = cos(2 * pi * t)
    let u = 2 * pi * t
    let f = t * 24
    func eyelids(_ center: Double, _ len: Double = 1.24) -> Double {
      max(0.12, clamp(abs(f - center) / len))
    }
    func ease(_ start: Double, _ end: Double) -> Double {
      let q = clamp((f - start) / (end - start))
      return q * q * (3 - 2 * q)
    }
    // The eyes lead the motion. The body eases through the change of direction.
    let look = tanh(2.25 * cos(u + 0.52))
    let turn = sin(u - 0.25)
    let lead = cos(u - 0.28)
    eyeSize = 1.1
    blink = eyelids(15)
    switch kind {
    case "nod":
      let tilt = ease(3, 7) - ease(7, 12) + 0.52 * (ease(11, 14) - ease(14, 19))
      dy = -1.42 + 1.45 * tilt - 0.18 * c
      dx = 0.15 * lead
      a = -0.07 + 0.07 * tilt
      height = 1 - 0.045 * tilt
      width = 1 + 0.035 * tilt
      ex = -9 + 6 * look
      ey = -7 + 31 * tilt
      blink = eyelids(7, 1.35)
    case "wink":
      let lean = ease(4, 9) - ease(12, 17)
      dy = -0.96 - 1.08 * turn
      dx = 0.12 + 0.42 * lead
      a = 0.07 * lead - 0.18 * lean
      ex = 9 * look
      ey = 7 + 3 * lean
      blink = 1
      eyeSize = 1.09 + 0.075 * lean
    case "snug":
      let lean = ease(1, 10) - ease(13, 22)
      dx = 0.14 - 1.13 * lean
      dy = -0.36 - 1.04 * lean
      a = -0.22 * lean + 0.055 * lead
      ex = 3 - 24 * lean
      ey = 7 - 12 * lean
      sleep = f >= 9 && f <= 13
      blink = 1 - 0.71 * lean
      width = 1 + 0.018 * lean
      height = 1 - 0.022 * lean
    case "sprout", "bloom", "maple", "frost":
      let flavor = kind == "sprout" ? 1.0 : kind == "maple" ? 0.81 : 0.71
      a = 0.10 * lead - 0.037 * sin(2 * u)
      dx = (kind == "maple" ? 0.82 : 0.41) * lead
      dy = -0.87 - flavor * 1.14 * turn
      width = 1.0 - 0.023 * turn
      height = 1.0 + 0.024 * turn
      ex = 16 * look
      ey = 4 - 6 * turn
      blink = eyelids(16, 1.18)
      if kind == "bloom" {
        smile = f >= 5 && f <= 8
        blink = 1 - 0.62 * (ease(2, 5) - ease(8, 11))
      }
      if kind == "frost" {
        ex = 3 + 13 * look
        ey = -2 - 8 * turn
      }
    case "brand":
      a = 0
      dy = 0
      dx = 0
      ex = 0
      ey = 0
      blink = 1
      eyeSize = 1.06
    case "breeze":
      // Soft hovering arc. The glance changes before the body turns.
      let u = 2 * pi * t
      let rise = sin(u - 0.25)
      let look = tanh(2.7 * cos(u + 0.52))
      let high = max(0.0, rise)
      let dip = max(0.0, -rise)
      dy = -0.97 - 1.68 * rise
      dx = 0.05 + 0.63 * cos(u - 0.12) + 0.23 * high
      width = 1.0 + 0.034 * dip - 0.059 * high
      height = 1.0 - 0.041 * dip + 0.034 * high
      a = 0.215 * cos(u - 0.38) - 0.048 * sin(2 * u)
      ex = 23 * look
      ey = 8.5 * cos(u + 0.4) - 5.5 * rise + 3
      eyeSize = 1.11 + 0.055 * rise
      blink = max(0.12, min(1, abs(t * 24 - 15) / 1.38))
    case "sail":
      // A small tilted oval with more horizontal than vertical travel.
      dx = 0.08 + 1.04 * cos(u - 0.32)
      dy = -0.86 - 0.87 * turn - 0.17 * sin(2 * u + 0.24)
      a = 0.18 * lead - 0.026 * sin(2 * u)
      width = 1.0 + 0.014 * lead - 0.018 * turn
      height = 1.0 + 0.016 * turn
      ex = 25.6 * look
      ey = 7 * cos(u + 0.3) + 4 - 4 * turn
      blink = eyelids(17, 1.22)
    case "grin":
      // The cheeks lift and hold, then the eyes reopen. No jump or impact.
      let warm = ease(3.5, 7.5) - ease(10, 14)
      dy = -0.94 - 1.15 * turn
      dx = 0.13 + 0.48 * cos(u - 0.3)
      a = 0.145 * lead - 0.085 * warm
      width = 1 + 0.035 * warm - 0.015 * turn
      height = 1 - 0.029 * warm + 0.018 * turn
      ex = 16 * look * (1 - warm)
      ey = 6 * lead + 5 + 7 * warm
      smile = f >= 6 && f <= 11
      blink = 1 - 0.76 * warm
    case "read":
      // Quiet breathing with one glance towards the point while the eyes reopen.
      let refocus = ease(3, 11) - ease(16, 21)
      dy = -0.69 - 0.47 * turn
      dx = 0.12 + 0.21 * lead
      a = 0.061 * lead - 0.035
      width = 1 - 0.014 * turn
      height = 1 + 0.014 * turn
      ex = -19 + 20 * refocus
      ey = -4 + 14 * refocus
      eyeSize = 1.065
      blink = eyelids(18, 1.08)
    case "Hand":
      // Look at the fingertip before the body drifts towards it.
      let focus = 0.5 - 0.5 * look
      dx = 0.58 * lead
      dy = -0.98 * turn + 0.14 * cos(2 * u)
      a = 0.125 * lead - 0.045
      width = 1 - 0.024 * turn
      height = 1 + 0.024 * turn
      ex = 6 - 30 * focus
      ey = 4 - 18 * focus
      eyeSize = 1.10 + 0.055 * focus
      blink = eyelids(16)
    case "No":
      // One soft head shake, then rest.
      let q = clamp((f - 2) / 15)
      let shake = sin(2 * pi * q) * squared(sin(pi * q))
      dx = 1.22 * shake
      dy = -0.34 * turn
      ex = 28 * shake - 8
      ey = 6
      a = 0.25 * shake
      blink = eyelids(19)
    case "AppStarting":
      // Follow the little progress dial without competing with it.
      ex = -10 + 14 * c
      ey = -9 + 14 * s
      a = 0.086 * lead
      dx = 0.18 * lead
      dy = 0.46 * turn
      blink = 1
    case "Help":
      let lean = 0.5 - 0.5 * look
      ex = 4 - 23 * lean
      ey = 6 - 19 * lean
      a = 0.06 - 0.29 * lean
      dx = 0.4 * lead
      dy = -0.78 * turn
      eyeSize = 1.07 + 0.113 * lean
      blink = eyelids(18)
    case "IBeam":
      // Keep the eye line below the active line of text.
      let scan = ease(1, 16) - ease(18, 22)
      ex = -21 + 36 * scan
      ey = -6 + 4 * scan
      a = -0.045 + 0.07 * scan
      dy = -0.29 * turn
      blink = eyelids(20, 1.08)
    case "Crosshair":
      ex = -18 + 4.5 * look
      ey = -12 + 3 * turn
      dy = -0.14 * turn
      height = 1 + 0.014 * turn
      width = 1 - 0.012 * turn
      blink = 1
    case "SizeAll":
      ex = 17 * cos(u + 0.4)
      ey = 17 * sin(u + 0.4) + 2
      dx = 0.36 * lead
      dy = 0.36 * turn
      a = 0.058 * lead
      blink = eyelids(17)
    case "SizeWE", "SizeNS", "SizeNWSE", "SizeNESW":
      let vector: [String: (Double, Double)] = [
        "SizeWE": (1, 0), "SizeNS": (0, 1), "SizeNWSE": (0.7071, 0.7071),
        "SizeNESW": (0.7071, -0.7071),
      ]
      let (x, y) = vector[kind]!
      ex = 21 * x * look
      ey = 4 + 20 * y * look
      dx = 0.53 * x * lead
      dy = 0.53 * y * lead
      a = 0.072 * x * lead
      blink = 1
    default: self.initClassic(kind, t)
    }
  }
  private mutating func initClassic(_ kind: String, _ t: Double) {
    eyeSize = 1
    blink = 1
    if kind == "still" { return }
    let s = sin(2 * pi * t)
    let c = cos(2 * pi * t)
    a = 0.05 * s
    dx = 0.14 * s
    dy = 0.43 * s
    ex = 4 * s
    ey = 1.5 * s
    let phase = (kind == "peek" || kind == "float") ? 0.83 : 0.702
    blink = max(0.115, clamp(abs(t - phase) / 0.059))
    switch kind {
    case "hop":
      // A preparation, a ballistic jump, a much smaller bounce, then a settle.
      let f = t * 24
      func arc(_ start: Double, _ stop: Double) -> Double {
        let q = clamp((f - start) / (stop - start))
        return 4 * q * (1 - q)
      }
      let jump = arc(3, 12)
      let recoil = arc(12, 17)
      let prep = gaussian((f - 2.3) / 1.18)
      let hit = gaussian((f - 12.15) / 0.95)
      let end = gaussian((f - 17.15) / 1.03)
      let compression = 0.86 * prep + hit + 0.42 * end
      let lift = jump + 0.29 * recoil
      dy = 0.23 + 0.85 * compression - 4.48 * lift
      dx = -0.24 * compression + 0.86 * jump + 0.29 * recoil
      width = 1.0 + 0.093 * compression - 0.092 * jump - 0.029 * recoil
      height = 1.0 - 0.16 * compression + 0.065 * jump + 0.02 * recoil
      a = -0.12 * prep + 0.24 * jump - 0.19 * recoil - 0.14 * hit + 0.09 * end
      eyeSize = 1.15 + 0.09 * jump - 0.07 * hit
      ex = -13 * prep + 20 * jump - 9 * recoil - 4 * hit
      ey = 16 * compression - 11 * jump + 18 * gaussian((f - 10.7) / 1.05)
      smile = (f >= 6 && f < 10)
      blink = max(0.1, min(1, abs(f - 12) / 1.15))
    case "float":
      dy = 1.13 * s
      dx = 0.31 * sin(4 * pi * t)
      a = 0.14 * s
      ex = 10 * s
    case "blink":
      blink = max(0.10, clamp(min(abs(t - 0.34), abs(t - 0.545)) / 0.062))
      dy = 0.23 * s
      ey = 4 * (1 - blink)
      ex = 9 * s
    case "peek":
      ex = 17 * tanh(2.4 * s)
      ey = 8 * c
      a = 0.185 * s
      dx = 0.48 * s
      eyeSize = 1 + 0.09 * c
    case "sleep":
      a = 0.065 * s
      dy = 0.41 * s
      ey = 20
      sleep = true
      height = 0.96 + 0.018 * s
    case "pop":
      let u = t * 2 * pi
      let flight = squared(max(0, sin(u)))
      let land = gaussian((t - 0.532) / 0.062)
      dy = 0.21 * s - 2.7 * flight + 0.55 * land
      width = 1 - 0.054 * flight + 0.094 * land
      height = 1 + 0.071 * flight - 0.113 * land
      ey = 13 * land - 6 * flight
      a = 0.09 * s
    case "happy":
      smile = true
      dy = 0.54 * sin(4 * pi * t)
      ey = 5
      a = 0.09 * s
    case "spin":
      a = 2 * pi * (t - sin(2 * pi * t) / (2 * pi))
      dy = 0.55 * s
      ex = 11 * sin(a)
    case "shy":
      a = -0.08 + 0.13 * s
      ex = -14 + 7 * s
      ey = 23 + 4 * c
      eyeSize = 0.87
    case "look":
      a = 0.1 * c
      ex = 19.5 + 11 * s
      ey = -4 + 3 * c
      dy = 0.44 * s
    case "bounce":
      let travel = t * 6
      let impulse = exp(-0.72 * travel) * sin(3.85 * travel)
      let settle = gaussian((t - 0.28) / 0.12)
      a = 0.35 * impulse
      dx = impulse
      dy = -1.12 * impulse
      eyeSize = 1 + 0.25 * settle
      ex = 22 * impulse
      ey = -12 * settle
    case "focus":
      ex = 5.6 * s
      ey = 16 + 5 * c
      eyeSize = 0.92
      dy = 0.09 * c
      a = 0.02 * s
    case "idle": break
    default: preconditionFailure("Unknown motion " + kind)
    }
  }
}

struct Layout {
  let size: Int
  let cx, cy, zoom, length: Double
  init(_ key: String) {
    switch key {
    case "brand": (size, cx, cy, zoom, length) = (38, 0, 0, 1, 0)
    case "nod", "wink", "snug", "sprout", "bloom", "maple", "frost":
      (size, cx, cy, zoom, length) = (38, 25.03, 25.03, 1.25, 3.12)
    case "breeze": (size, cx, cy, zoom, length) = (38, 25.03, 25.03, 1.25, 2.08)
    case "sail": (size, cx, cy, zoom, length) = (38, 25.03, 25.03, 1.25, 3.12)
    case "grin": (size, cx, cy, zoom, length) = (38, 25.03, 25.03, 1.25, 3.12)
    case "read": (size, cx, cy, zoom, length) = (38, 25.03, 25.03, 1.25, 4.16)
    case "Hand": (size, cx, cy, zoom, length) = (38, 25.55, 25.68, 1.19, 2.08)
    case "Help", "No": (size, cx, cy, zoom, length) = (36, 24.15, 23.96, 1.16, 3.12)
    case "AppStarting": (size, cx, cy, zoom, length) = (36, 24.15, 23.96, 1.16, 1.56)
    case "IBeam": (size, cx, cy, zoom, length) = (32, 21.58, 23.08, 0.89, 4.16)
    case "Crosshair": (size, cx, cy, zoom, length) = (32, 21.37, 21.58, 0.90, 4.16)
    case "SizeAll", "SizeWE", "SizeNS", "SizeNWSE", "SizeNESW":
      (size, cx, cy, zoom, length) = (32, 21.94, 22.15, 0.97, 3.12)
    case "blink": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 2.64)
    case "bounce": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 2.52)
    case "float": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 3.36)
    case "happy": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 2.88)
    case "idle": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 3.12)
    case "look": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 3.12)
    case "peek": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 2.88)
    case "pop": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 2.16)
    case "shy": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 3.36)
    case "sleep": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 3.84)
    case "spin": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 2.64)
    case "still": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 0.0)
    case "focus": (size, cx, cy, zoom, length) = (32, 21.52, 21.65, 1, 3.12)
    case "hop": (size, cx, cy, zoom, length) = (40, 26.18, 26.18, 1.35, 1.56)
    default: preconditionFailure("Unknown layout " + key)
    }
  }
}
// Shade the curved rim and the reflection in a fixed light field while the silhouette turns.
func bodyImage(_ pose: Pose, _ n: Int) -> CGImage {
  let b = canvas(n, n)
  let pixels = b.data!.assumingMemoryBound(to: UInt8.self)
  let unit = 310 / Double(n)
  let angle = pose.a * 4096 / (2 * pi)
  for y in 0..<n {
    let v = (Double(y) + 0.5) * unit - 155
    for x in 0..<n {
      let u = (Double(x) + 0.5) * unit - 155
      let rad = sqrt(u * u + v * v)
      let idx = atan2(v, u) * (4096 / (2 * pi)) - angle + 12288
      let j = Int(idx)
      let edge =
        contour[j & 4095] + (idx - Double(j)) * (contour[(j + 1) & 4095] - contour[j & 4095])
      let depth = edge - rad
      let i = 4 * (y * n + x)
      if depth < -16 { continue }
      let side = max(0.0, (u * 0.83 + v * 1.08) / 166.0)
      let reflection = exp(-squared((u - v + 1) / 48) - squared((u + v + 159) / 23))
      let soft = exp(-squared((u + 74) / 70) - squared((v + 70) / 70))
      let shadow =
        (13 + 13 * side) * exp(-max(0, depth) / 16.5) + side * 4.2 + 3.4 * pow(rad / 142, 4)
      let glow = 33 * reflection + 8.8 * soft
      let fill = clamp(0.5 + depth / unit)
      let edgeTint = clamp(0.5 + (depth + 5.6) / unit)
      let base = 0.36 * edgeTint + 0.15 * gaussian((depth + 0.6) / 9.7)
      let under = (1 - fill) * base
      pixels[i] = UInt8(clamping: Int(min(255, 233.7 - shadow + glow) * fill + under * 57))
      pixels[i + 1] = UInt8(
        clamping: Int(min(255, 236.8 - shadow * 0.97 + glow * 0.98) * fill + under * 69))
      pixels[i + 2] = UInt8(
        clamping: Int(min(255, 249.2 - shadow * 0.65 + glow * 0.71) * fill + under * 99))
      pixels[i + 3] = UInt8(clamping: Int((fill + under) * 255))
    }
  }
  return b.makeImage()!
}
extension Paint {
  // Details are built in the cloud's coordinate system so the ornament stays attached.
  func trim(_ kind: String, _ t: Double, _ pose: Pose) {
    guard ["sprout", "bloom", "maple", "frost"].contains(kind) else { return }
    let u = 2 * pi * t
    g.saveGState()
    defer { g.restoreGState() }
    g.rotate(by: pose.a * 0.74)
    g.setShadow(offset: CGSize(width: 0, height: -0.9), blur: 1.2, color: col(0x294068, 0.19))
    switch kind {
    case "sprout":
      g.translateBy(x: 9, y: -112)
      g.rotate(by: 0.16 * sin(u - 0.46))
      let stalk = CGMutablePath()
      stalk.move(to: pt(0, 7))
      stalk.addQuadCurve(to: pt(6, -38), control: pt(0, -18))
      trace(stalk, 10, 0x377C63)
      for sign in [-1.0, 1.0] {
        g.saveGState()
        g.scaleBy(x: sign, y: 1)
        g.translateBy(x: sign * 4, y: -23)
        g.rotate(by: sign < 0 ? 0.19 : -0.05)
        let leaf = CGMutablePath()
        leaf.move(to: pt(0, -2))
        leaf.addCurve(to: pt(57, -39), control1: pt(0, -38), control2: pt(25, -51))
        leaf.addCurve(to: pt(0, -2), control1: pt(54, -13), control2: pt(36, 8))
        leaf.closeSubpath()
        shade(leaf, sign > 0 ? 0x80D898 : 0xABE2A1, 0x367B60, 5.7)
        g.restoreGState()
      }
    case "bloom":
      g.translateBy(x: 86, y: -90)
      g.rotate(by: -0.24 + 0.29 * sin(u - 0.47))
      let flower = CGMutablePath()
      for k in 0..<120 {
        let v = Double(k) * pi / 60
        let r = 45 + 11 * cos(5 * v)
        let z = pt(r * sin(v), -r * cos(v))
        if k == 0 { flower.move(to: z) } else { flower.addLine(to: z) }
      }
      flower.closeSubpath()
      shade(flower, 0xFFD77B, 0xB5703D, 5.1)
      dot(0, 0, 19, 19, 0xE79845)
      dot(0, -2, 14, 14, 0xFFF8CD)
    case "maple":
      g.translateBy(x: 65, y: -104)
      g.rotate(by: 0.36 + 0.21 * sin(u - 0.3))
      let m = CGMutablePath()
      m.move(to: pt(0, -62))
      for sign in [1.0, -1.0] {
        let nodes = [
          pt(15, -29), pt(33, -42), pt(27, -5), pt(57, -19), pt(47, 3), pt(60, 9), pt(25, 29),
          pt(30, 41), pt(0, 34),
        ]
        for node in (sign > 0 ? nodes : Array(nodes.reversed())) {
          m.addLine(to: pt(node.x * sign, node.y))
        }
      }
      m.closeSubpath()
      shade(m, 0xFF9465, 0xB6503C, 5.8)
      line([pt(0, 52), pt(0, -16)], 6, 0xB6503C)
    case "frost":
      g.translateBy(x: 86, y: -94)
      g.rotate(by: 0.17 * sin(u))
      for (thick, hue) in [(18.0, 0x467FAC), (8.5, 0xD6F7FF)] {
        for _ in 0..<6 {
          line([pt(0, 0), pt(0, -48)], thick, hue)
          line([pt(-13, -39), pt(0, -26), pt(13, -39)], thick - 1, hue)
          g.rotate(by: pi / 3)
        }
      }
      dot(0, 0, 11, 11, 0xffffff)
    default: break
    }
  }
}

extension Paint {
  func cloud(_ mood: String, _ t: Double, _ role: String) {
    let pose = Pose(mood, t)
    let layout = Layout(mood)
    g.saveGState()
    defer { g.restoreGState() }
    let shift = role == "Hand" && mood == "idle" ? 0.95 : 0
    g.translateBy(
      x: layout.cx + pose.dx * layout.zoom + shift, y: layout.cy + pose.dy * layout.zoom + shift)
    g.scaleBy(x: layout.zoom, y: layout.zoom)
    let a = role == "Arrow" ? 0.0620 : 0.0576
    g.scaleBy(x: a * pose.width, y: a * pose.height)
    g.saveGState()
    g.scaleBy(x: 1, y: -1)
    g.interpolationQuality = .high
    g.draw(
      bodyImage(pose, mood == "brand" ? 768 : 216),
      in: CGRect(x: -155, y: -155, width: 310, height: 310))
    g.restoreGState()
    trim(mood, t, pose)
    g.rotate(by: 0.025 * sin(t * 2 * pi))
    for side in [-1.0, 1.0] {
      let x = -6.2 + side * 27.15 + pose.ex
      let y = -32.3 + pose.ey
      if mood == "wink" && side > 0 && t * 24 >= 8 && t * 24 <= 12 {
        let wink = CGMutablePath()
        wink.move(to: pt(x + 13, y - 9))
        wink.addQuadCurve(to: pt(x - 12, y + 3), control: pt(x + 4, y - 8))
        wink.addQuadCurve(to: pt(x + 13, y + 8), control: pt(x + 5, y + 3))
        trace(wink, 10, 0x14151A)
      } else if pose.sleep || pose.smile {
        let arc = CGMutablePath()
        arc.move(to: pt(x - 12.1, y))
        arc.addQuadCurve(to: pt(x + 12.1, y), control: pt(x, y + (pose.smile ? -19 : 12)))
        trace(arc, 10, 0x13151A)
      } else {
        let rx = 13.15 * pose.eyeSize
        let ry = 20.15 * pose.eyeSize * pose.blink
        if ry < 5 {
          pill(x, y, rx * 1.86, 6.7, 0x101114)
        } else {
          dot(x, y, rx, ry, 0x0B0B0C)
          dot(x, y - ry * 0.08, rx * 0.84, ry * 0.86, 0x151518)
          dot(x - rx * 0.41, y - ry * 0.31, rx * 0.22, ry * 0.32, 0x242428, 0.85)
        }
      }
    }
  }
}
let roles = [
  "Hand", "No", "AppStarting", "Help", "IBeam", "Crosshair", "SizeAll", "SizeWE", "SizeNS",
  "SizeNWSE", "SizeNESW",
]
func canvas(_ w: Int, _ h: Int) -> CGContext {
  CGContext(
    data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 4 * w, space: space,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
func png(_ source: CGImage) -> Data {
  let d = NSMutableData()
  let enc = CGImageDestinationCreateWithData(d, "public.png" as CFString, 1, nil)!
  CGImageDestinationAddImage(enc, source, nil)
  precondition(CGImageDestinationFinalize(enc))
  return d as Data
}
func field(_ key: String) -> Int { Layout(key).size }
func makeStrip(_ mood: String, _ role: String, _ n: Int, _ dim: Int) -> CGImage {
  let out = canvas(dim, dim * n)
  for i in 0..<n {
    let scale = (dim > 80 ? 1 : 4)
    let core = canvas(dim * scale, dim * scale)
    core.translateBy(x: 0, y: Double(dim * scale))
    core.scaleBy(
      x: Double(dim * scale) / Double(field(mood)), y: Double(-dim * scale) / Double(field(mood)))
    let t = Double(i) / Double(n)
    let draw = Paint(g: core)
    draw.mainMark(role, t)
    draw.cloud(mood, t, role)
    out.interpolationQuality = .high
    out.draw(core.makeImage()!, in: CGRect(x: 0, y: (n - 1 - i) * dim, width: dim, height: dim))
  }
  return out.makeImage()!
}
func encode(_ mood: String, _ role: String, _ duration: Double) -> [String: Any] {
  let n = duration == 0 ? 1 : 24
  let xy: CGPoint
  switch role {
  case "Arrow", "AppStarting", "Help": xy = pt(2, 2)
  case "Hand": xy = pt(8, 2.5)
  default: xy = pt(9, 9)
  }
  let size = field(mood)
  let reps = [size, size * 2].map { png(makeStrip(mood, role, n, $0)) }
  return [
    "w": Double(size), "h": Double(size), "x": xy.x, "y": xy.y, "frames": n,
    "delay": duration / Double(n), "reps": reps,
  ]
}
func faceBadge(_ side: Int) -> CGImage {
  let g = canvas(side, side)
  g.translateBy(x: Double(side) / 2, y: Double(side) / 2)
  g.scaleBy(x: Double(side) / 19.0, y: Double(-side) / 19.0)
  Paint(g: g).cloud("brand", 0, "Arrow")
  return g.makeImage()!
}
func appMark(_ size: Int, _ face: CGImage) -> CGImage {
  let g = canvas(size, size)
  g.translateBy(x: 0, y: CGFloat(size))
  g.scaleBy(x: Double(size) / 1024, y: Double(-size) / 1024)
  let plate = CGPath(
    roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 188,
    cornerHeight: 188, transform: nil)
  g.saveGState()
  g.setShadow(
    offset: CGSize(width: 0, height: -Double(size) * 0.012), blur: Double(size) * 0.021,
    color: col(0x243259, 0.26))
  g.setFillColor(col(0xFAFAFF))
  g.addPath(plate)
  g.fillPath()
  g.restoreGState()
  g.saveGState()
  g.addPath(plate)
  g.clip()
  let colors = [col(0xCBEEFF), col(0x88B5FC), col(0xA49AFA)] as CFArray
  let fill = CGGradient(colorsSpace: space, colors: colors, locations: [0, 0.54, 1])!
  g.drawLinearGradient(
    fill, start: pt(262, 102), end: pt(740, 920),
    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
  func shine(_ x: Double, _ y: Double, _ r: Double, _ tone: Int, _ opacity: Double) {
    let gloss = CGGradient(
      colorsSpace: space, colors: [col(tone, opacity), col(tone, 0)] as CFArray, locations: [0, 1])!
    g.drawRadialGradient(
      gloss, startCenter: pt(x, y), startRadius: 0, endCenter: pt(x, y), endRadius: r, options: [])
  }
  shine(842, 844, 537, 0xE9CCFD, 0.74)
  shine(159, 116, 398, 0xEBFFFE, 0.85)
  shine(59, 811, 448, 0xB2DAFF, 0.68)
  g.restoreGState()
  Paint(g: g).trace(plate, 6, 0xE2EDFF)
  g.saveGState()
  g.setShadow(
    offset: CGSize(width: 0, height: -Double(size) * 0.029), blur: Double(size) * 0.042,
    color: col(0x3449A0, 0.39))
  g.translateBy(x: 601, y: 567)
  g.scaleBy(x: 1, y: -1)
  g.interpolationQuality = .high
  g.draw(face, in: CGRect(x: -300, y: -300, width: 600, height: 600))
  g.restoreGState()
  // The arrow has the same rounded contour as the desktop mark and a softer icon-scale keyline.
  g.saveGState()
  g.translateBy(x: 179, y: 170)
  g.scaleBy(x: 17.7, y: 17.7)
  g.setShadow(
    offset: CGSize(width: 0, height: -Double(size) * 0.014), blur: Double(size) * 0.017,
    color: col(0x343F8D, 0.29))
  let p = CGMutablePath()
  p.move(to: pt(1.62, 3.47))
  p.addCurve(to: pt(4.65, 2.19), control1: pt(1.61, 1.79), control2: pt(3.46, 1.04))
  p.addLine(to: pt(13.58, 10.92))
  p.addCurve(to: pt(12.57, 14.00), control1: pt(14.72, 12.03), control2: pt(14.11, 13.84))
  p.addCurve(to: pt(4.79, 17.60), control1: pt(9.53, 14.26), control2: pt(7.10, 15.41))
  p.addCurve(to: pt(1.62, 16.3), control1: pt(3.55, 18.77), control2: pt(1.62, 18.05))
  p.closeSubpath()
  Paint(g: g).shade(p, 0xFFFFFF, 0x304279, 1.18)
  g.restoreGState()
  return g.makeImage()!
}
// Build all desktop sprites and previews. The renderer never registers a cursor.
guard CommandLine.arguments.count == 2 else { fatalError("Usage: render <build-directory>") }
let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let assets = root.appendingPathComponent("Resources")
let source = try Data(contentsOf: URL(fileURLWithPath: "Artwork/Choices.json"))
let choices = try JSONSerialization.jsonObject(with: source) as! [[String: Any]]
var catalog = [String: Any]()
for entry in choices {
  let key = entry["id"] as! String
  precondition(key.hasPrefix("sky-") && catalog[key] == nil)
  let name = String(key.dropFirst(4))
  let layout = Layout(name)
  let size = layout.size == 32 ? 224 : layout.size * 6
  let sheet = makeStrip(name, "Arrow", layout.length == 0 ? 1 : 24, size)
  try png(sheet).write(to: assets.appendingPathComponent(key + ".png"))
  catalog[key] = encode(name, "Arrow", layout.length)
}
let precisionRoles: Set<String> = [
  "IBeam", "Crosshair", "SizeAll", "SizeWE", "SizeNS", "SizeNWSE", "SizeNESW",
]
for role in roles {
  let layout = Layout(role)
  let key = "sky-wind-" + role
  let preview = makeStrip(role, role, 24, layout.size * 6)
  try png(preview).write(to: assets.appendingPathComponent(key + ".png"))
  catalog[key] = encode(role, role, layout.length)
  let small = precisionRoles.contains(role) ? "focus" : "idle"
  catalog["sky-role-" + role] = encode(small, role, role == "AppStarting" ? 1.44 : 3.12)
}
let library: [String: Any] = ["choices": choices, "icons": catalog]
let encoded = try PropertyListSerialization.data(
  fromPropertyList: library, format: .binary, options: 0)
try encoded.write(to: assets.appendingPathComponent("Library.plist"))
print("Rendered", choices.count, "designs and", roles.count, "supporting cursor types in two sizes")
let face = faceBadge(768)
let smallFace = faceBadge(160)
try png(smallFace).write(to: assets.appendingPathComponent("Dot.png"))
let mark = appMark(1024, face)
let iconset = root.appendingPathComponent("DotCursor.iconset")
for base in [16, 32, 128, 256, 512] {
  for factor in 1...2 {
    let size = base * factor
    let ctx = canvas(size, size)
    ctx.interpolationQuality = .high
    ctx.draw(mark, in: CGRect(x: 0, y: 0, width: size, height: size))
    let suffix = factor == 2 ? "@2x" : ""
    try png(ctx.makeImage()!).write(
      to: iconset.appendingPathComponent("icon_\(base)x\(base)\(suffix).png"))
  }
}
