fn main(){
  // advance_by path >=32 with multi-byte chars
  let alpha=['a','é','€','😀'];
  let mut seed=12345u64; let mut bad=0;
  for _ in 0..20000 { let mut h=vec![]; seed=seed.wrapping_mul(6364136223846793005).wrapping_add(1); let len=(seed>>33)%200;
    for _ in 0..len { seed=seed.wrapping_mul(6364136223846793005).wrapping_add(1); h.push(alpha[((seed>>33)%4) as usize]); }
    let s:String=h.iter().collect();
    for j in [0,1,31,32,33,34,63,64,65,100,199,200,201] { let a:Vec<char>=s.chars().skip(j).collect(); let b:Vec<char>=h.iter().skip(j).cloned().collect(); if a!=b {bad+=1;}
      let mut it=s.chars(); let r=it.nth(j); if r!=h.get(j).cloned(){bad+=1;} let rest:Vec<char>=it.collect(); let e:Vec<char>=h.iter().skip(j+1).cloned().collect(); if rest!=e{bad+=1;} }
    let sh=s.chars().size_hint(); if !(sh.0<=h.len() && h.len()<=sh.1.unwrap()){bad+=1;}
  }
  println!("bad {}",bad);
  let mut it="a".rsplitn(5,'.'); println!("{:?} {:?} {:?}", it.next(), format!("{:?}",it), it.next()); println!("{:?}", it);
  println!("{:?}", "".split('X').size_hint());
}
