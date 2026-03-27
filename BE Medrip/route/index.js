router.get('/',function(req, res, next){
res.send('Hello World')
})

const User = require("../modal/user.modal")