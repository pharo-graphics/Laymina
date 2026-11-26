"
I am signaled when an `LmGraph` is built wrongly: a model added twice, a parent or an edge end that does not belong to the graph, a missing model, or a change of model comparison after nodes were added.

## Examples

```
LmInvalidGraphError instanceDuplicateModel
```

## Design Rationale

- Graphs are validated once, while they are built, so layouts never meet an invalid graph and never signal me.

## Usage

`LmGraph` signals me from its adding and lookup messages; callers building graphs may handle me.
"
Class {
	#name : 'LmInvalidGraphError',
	#superclass : 'Error',
	#category : 'Laymina-Graph',
	#package : 'Laymina',
	#tag : 'Graph'
}

{ #category : 'instances' }
LmInvalidGraphError class >> instanceDuplicateModel [
	"The error signaled when a model gets a second node."

	<sampleInstance>
	^ [
		  | graph |
		  graph := LmGraph new.
		  graph addNode: #a extent: 1 @ 1.
		  graph addNode: #a extent: 1 @ 1 ]
		  on: self
		  do: [ :error | error return: error ]
]
