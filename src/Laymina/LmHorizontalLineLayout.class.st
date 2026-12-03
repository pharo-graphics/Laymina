"
I put nodes in one row, from left to right. See `LmLineLayout`.

```
   [a]  [bb]  [c]      gap apart, aligned on start,
         [bb]          center or end (top, middle, bottom)
```

## Examples

```
LmHorizontalLineLayout exampleCollectionHierarchy
```
"
Class {
	#name : 'LmHorizontalLineLayout',
	#superclass : 'LmLineLayout',
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmHorizontalLineLayout class >> description [

	^ 'Puts the nodes in one row, from left to right, in their order.'
]

{ #category : 'describing' }
LmHorizontalLineLayout class >> layoutName [

	^ 'Horizontal line'
]

{ #category : 'private' }
LmHorizontalLineLayout >> crossOf: anExtent [

	^ anExtent y
]

{ #category : 'private' }
LmHorizontalLineLayout >> mainOf: anExtent [

	^ anExtent x
]

{ #category : 'private' }
LmHorizontalLineLayout >> pointAlong: aMainCoordinate across: aCrossCoordinate [

	^ aMainCoordinate @ aCrossCoordinate
]
