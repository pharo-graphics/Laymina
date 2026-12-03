"
I put nodes in one column, from top to bottom. See `LmLineLayout`.

```
   [a]      gap apart, aligned on start, center
   [bbb]    or end (left, middle, right)
   [c]
```

## Examples

```
LmVerticalLineLayout exampleCollectionHierarchy
```
"
Class {
	#name : 'LmVerticalLineLayout',
	#superclass : 'LmLineLayout',
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmVerticalLineLayout class >> description [

	^ 'Puts the nodes in one column, from top to bottom, in their order.'
]

{ #category : 'describing' }
LmVerticalLineLayout class >> layoutName [

	^ 'Vertical line'
]

{ #category : 'private' }
LmVerticalLineLayout >> crossOf: anExtent [

	^ anExtent x
]

{ #category : 'private' }
LmVerticalLineLayout >> mainOf: anExtent [

	^ anExtent y
]

{ #category : 'private' }
LmVerticalLineLayout >> pointAlong: aMainCoordinate across: aCrossCoordinate [

	^ aCrossCoordinate @ aMainCoordinate
]
