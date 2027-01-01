use super::*;

fn unit(x: &str) -> Option<(char, f64)> {
    Some(match x {
        "mm" => ('m', 0.001),
        "cm" => ('m', 0.01),
        "m" => ('m', 1.),
        "km" => ('m', 1000.),
        "mi" => ('m', 1609.344),
        "ft" => ('m', 0.3048),
        "in" => ('m', 0.0254),
        "g" => ('g', 1.),
        "kg" => ('g', 1000.),
        "lb" => ('g', 453.59237),
        "s" => ('s', 1.),
        "min" => ('s', 60.),
        "h" => ('s', 3600.),
        "mb" => ('b', 1.),
        "gb" => ('b', 1000.),
        _ => return None,
    })
}
// Parser de expressões limitado a números, parênteses e operadores aritméticos.
fn expr(input: &mut &str, min: u8) -> Option<f64> {
    *input = input.trim_start();
    let mut x = match input.as_bytes().first()? {
        b'(' | b'-' | b'+' => {
            let op = input.as_bytes()[0];
            *input = &input[1..];
            if op == b'(' {
                let v = expr(input, 0)?;
                *input = input.trim_start().strip_prefix(')')?;
                v
            } else {
                let v = expr(input, 3)?;
                if op == b'-' {
                    -v
                } else {
                    v
                }
            }
        }
        _ => {
            let end = input
                .find(|c: char| !c.is_ascii_digit() && c != '.')
                .unwrap_or(input.len());
            let v = input[..end].parse::<f64>().ok()?;
            *input = &input[end..];
            v
        }
    };
    loop {
        *input = input.trim_start();
        let (op, prec) = if input.starts_with("**") {
            ("**", 4)
        } else {
            match input.get(..1) {
                Some(o @ ("+" | "-")) => (o, 1),
                Some(o @ ("*" | "/" | "%")) => (o, 2),
                _ => break,
            }
        };
        if prec < min {
            break;
        }
        *input = &input[op.len()..];
        let y = expr(input, if prec == 4 { 4 } else { prec + 1 })?;
        x = match op {
            "+" => x + y,
            "-" => x - y,
            "*" => x * y,
            "/" => x / y,
            "%" => x - y * (x / y).floor(),
            _ => x.powf(y),
        };
        if !x.is_finite() {
            return None;
        }
    }
    Some(x)
}
fn calc(term: &str) -> Option<f64> {
    if term.len() > 120 {
        return None;
    }
    let raw = term.to_lowercase().replace(',', ".");
    let mut input = raw.trim();
    if let Some(c) = Regex::new(r"^(-?[.\d]+)\s*([a-z]+)\s+(?:em|to|para)\s+([a-z]+)$")
        .ok()?
        .captures(input)
    {
        let x = c[1].parse::<f64>().ok()?;
        return match (&c[2], &c[3]) {
            ("c", "f") => Some(x * 1.8 + 32.),
            ("f", "c") => Some((x - 32.) / 1.8),
            (a, b) => {
                let (l, r) = (unit(a)?, unit(b)?);
                (l.0 == r.0).then_some(x * l.1 / r.1)
            }
        };
    }
    let x = expr(&mut input, 0)?;
    input.is_empty().then_some(x)
}
impl App {
    pub fn search(&self, kind: &str, term: &str) -> Result<()> {
        let q = term.to_lowercase();
        match kind {
            "=" => {
                if let Some(v) = calc(term) {
                    println!("{v}")
                }
            }
            "clip" => {
                if self.profile()?["clipboard"] == true {
                    for l in out(&["cliphist", "list"]).lines().take(150) {
                        if l.to_lowercase().contains(&q) {
                            println!("{l}")
                        }
                    }
                }
            }
            ":" => {
                let alias = match q.as_str() {
                    "lua" => "moon",
                    "sol" => "sun",
                    "amor" => "heart",
                    "gato" => "cat",
                    "fogo" => "fire",
                    "feliz" => "smiling",
                    "rosto" => "face",
                    other => other,
                }
                .to_uppercase();
                for line in include_str!("emoji.tsv").lines() {
                    if let Some((emoji, name)) = line.split_once('\t') {
                        if name.contains(&alias) {
                            println!("{emoji}")
                        }
                    }
                }
            }
            "#" if q.chars().count() >= 2 => {
                // Bound traversal so a large HOME cannot stall the launcher.
                const MAX_VISITED: usize = 10_000;
                const MAX_DEPTH: usize = 8;
                let mut stack = vec![(self.home.clone(), 0usize)];
                let mut visited = 0usize;
                let mut hits = 0usize;
                while let Some((dir, depth)) = stack.pop() {
                    for f in entries(dir) {
                        visited += 1;
                        if visited > MAX_VISITED {
                            return Ok(());
                        }
                        let name = f.file_name().unwrap_or_default().to_string_lossy();
                        if name.starts_with('.') || name == "node_modules" {
                            continue;
                        }
                        if name.to_lowercase().contains(&q) && !st(&f).contains('\n') {
                            println!("{}", f.display());
                            hits += 1;
                            if hits >= 60 {
                                return Ok(());
                            }
                        }
                        if depth < MAX_DEPTH && !f.is_symlink() && f.is_dir() {
                            stack.push((f, depth + 1));
                        }
                    }
                }
            }
            _ => {}
        }
        Ok(())
    }
}
#[test]
fn arithmetic() {
    for (q, a) in [
        ("6*(1+2)", 18.),
        ("2**3**2", 512.),
        ("-2**2", -4.),
        ("1,5 km em m", 1500.),
        ("32 f to c", 0.),
    ] {
        assert_eq!(calc(q), Some(a));
    }
    for q in [
        "open('abc')",
        "().__class__",
        "[0]*100",
        "True",
        "1/0",
        "-",
        "1 kg em m",
    ] {
        assert_eq!(calc(q), None)
    }
}
