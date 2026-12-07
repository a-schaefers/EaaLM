impl<T> Report for Book<T>
where
    T: Display,
{
    fn print(&self) {
        let best = self
            .entries
            .iter()
            .filter(|entry| entry.grade > 3)
            .count();
        match best {
            0 => println!("none"),
            _ => {
                println!("{}", best);
            }
        }
    }
}
