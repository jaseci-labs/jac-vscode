node City {
    has name: str;
}

edge Road: City --> City {
    has km: int;
}

with entry {
    a = City(name="Colombo");
    b = City(name="Kandy");
    root ++> a;
    a +>: Road(km=115) :+> b;
    print("graph ready");
}
