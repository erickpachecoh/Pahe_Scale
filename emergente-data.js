/* ============================================================
   DATOS DEL CATÁLOGO LA EMERGENTE × PAHE SCALE
   
   ✅ Los números de WhatsApp NO están aquí.
   Se resuelven en la Netlify Function (/api/get-wa-link)
   usando las variables de entorno WA_MARCA_1, WA_MARCA_2, etc.
   
   Para agregar una marca nueva: copia un bloque y cambia id, nombre,
   instagram, categoria, foto, descripcion y productos.
   ============================================================ */

const CATEGORIAS = {
    'A': [{ id: 'arte', nombre: 'Arte' }, { id: 'artesanias', nombre: 'Artesanías' }],
    'B': [{ id: 'bisuteria', nombre: 'Bisutería' }, { id: 'bolsos', nombre: 'Bolsos' }],
    'C': [{ id: 'ceramica', nombre: 'Cerámica' }, { id: 'comida', nombre: 'Comida' }, { id: 'cosmeticos', nombre: 'Cosméticos' }, { id: 'cuero', nombre: 'Cuero' }],
    'D': [{ id: 'decoracion', nombre: 'Decoración' }],
    'F': [{ id: 'fotografia', nombre: 'Fotografía' }],
    'G': [{ id: 'gastronomia', nombre: 'Gastronomía' }],
    'H': [{ id: 'hogar', nombre: 'Hogar' }],
    'I': [{ id: 'ilustracion', nombre: 'Ilustración' }],
    'J': [{ id: 'joyeria', nombre: 'Joyería' }],
    'L': [{ id: 'libros', nombre: 'Libros' }],
    'M': [{ id: 'moda', nombre: 'Moda' }, { id: 'musica', nombre: 'Música' }],
    'P': [{ id: 'papeleria', nombre: 'Papelería' }, { id: 'perfumes', nombre: 'Perfumes' }, { id: 'plantas', nombre: 'Plantas' }],
    'R': [{ id: 'reposteria', nombre: 'Repostería' }, { id: 'ropa', nombre: 'Ropa' }],
    'T': [{ id: 'textiles', nombre: 'Textiles' }],
    'V': [{ id: 'velas', nombre: 'Velas' }]
};

const MARCAS = [
    /* ⬇️ MARCA 1 — Reemplazar con datos reales */
    {
        id: 'marca-1',
        nombre: 'Nombre de la marca',
        instagram: 'usuario_instagram',
        categoria: 'arte',
        foto: 'img/emergente/marca-1/logo.jpg',
        descripcion: 'Descripción breve de la marca (1-2 líneas).',
        productos: [
            { nombre: 'Producto A', foto: 'img/emergente/marca-1/producto-1.jpg', descripcion: 'Descripción con medidas o tallas.' },
            { nombre: 'Producto B', foto: 'img/emergente/marca-1/producto-2.jpg', descripcion: 'Descripción del segundo producto.' }
        ]
    },
    /* ⬇️ MARCA 2 */
    {
        id: 'marca-2',
        nombre: 'Nombre de la marca',
        instagram: 'usuario_instagram',
        categoria: 'musica',
        foto: 'img/emergente/marca-2/logo.jpg',
        descripcion: 'Descripción breve de la marca.',
        productos: [
            { nombre: 'Producto A', foto: 'img/emergente/marca-2/producto-1.jpg', descripcion: 'Descripción del producto.' },
            { nombre: 'Producto B', foto: 'img/emergente/marca-2/producto-2.jpg', descripcion: 'Descripción del producto.' }
        ]
    },
    /* ⬇️ MARCA 3 */
    {
        id: 'marca-3',
        nombre: 'Nombre de la marca',
        instagram: 'usuario_instagram',
        categoria: 'bisuteria',
        foto: 'img/emergente/marca-3/logo.jpg',
        descripcion: 'Descripción breve de la marca.',
        productos: [
            { nombre: 'Producto A', foto: 'img/emergente/marca-3/producto-1.jpg', descripcion: 'Descripción del producto.' },
            { nombre: 'Producto B', foto: 'img/emergente/marca-3/producto-2.jpg', descripcion: 'Descripción del producto.' }
        ]
    }
];